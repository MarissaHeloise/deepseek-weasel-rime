"""Headless librime probe for the IME benchmark.

Drives rime.dll directly through the C API against an isolated copy of a Rime
user directory. Never touches the live WeaselServer or the real user config.
"""
import ctypes
import glob
import json
import os
import sys
import time
from ctypes import (POINTER, Structure, byref, c_char_p, c_int, c_size_t,
                    c_uint, c_uint64, c_void_p)

BENCH = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.dirname(BENCH)


def find_rime_dir():
    """Locate a Weasel installation containing rime.dll + data/."""
    import winreg
    cands = []
    env = os.environ.get("RIME_DIR")
    if env:
        cands.append(env)
    for hive in (winreg.HKEY_CURRENT_USER, winreg.HKEY_LOCAL_MACHINE):
        try:
            with winreg.OpenKey(hive, r"Software\Rime\Weasel") as k:
                v, _ = winreg.QueryValueEx(k, "InstallDir")
                cands.append(v)
        except OSError:
            pass
    cands.append(r"I:\Rime\weasel-0.18.0")
    for base in (os.environ.get("ProgramFiles"), os.environ.get("ProgramFiles(x86)")):
        if base:
            cands += sorted(glob.glob(os.path.join(base, "Rime", "weasel-*")), reverse=True)
    for c in cands:
        if c and os.path.isfile(os.path.join(c, "rime.dll")):
            return c
    return env or r"I:\Rime\weasel-0.18.0"


RIME_DIR = find_rime_dir()
DLL_PATH = os.path.join(RIME_DIR, "rime.dll")
SHARED_DIR = os.path.join(RIME_DIR, "data")

Bool = c_int
RimeSessionId = c_size_t


class RimeTraits(Structure):
    _fields_ = [
        ("data_size", c_int),
        ("shared_data_dir", c_char_p),
        ("user_data_dir", c_char_p),
        ("distribution_name", c_char_p),
        ("distribution_code_name", c_char_p),
        ("distribution_version", c_char_p),
        ("app_name", c_char_p),
        ("modules", POINTER(c_char_p)),
        ("min_log_level", c_int),
        ("log_dir", c_char_p),
        ("prebuilt_data_dir", c_char_p),
        ("staging_dir", c_char_p),
    ]


class RimeComposition(Structure):
    _fields_ = [("length", c_int), ("cursor_pos", c_int), ("sel_start", c_int),
                ("sel_end", c_int), ("preedit", c_char_p)]


class RimeCandidate(Structure):
    _fields_ = [("text", c_char_p), ("comment", c_char_p), ("reserved", c_void_p)]


class RimeMenu(Structure):
    _fields_ = [("page_size", c_int), ("page_no", c_int), ("is_last_page", Bool),
                ("highlighted_candidate_index", c_int), ("num_candidates", c_int),
                ("candidates", POINTER(RimeCandidate)), ("select_keys", c_char_p)]


class RimeContext(Structure):
    _fields_ = [("data_size", c_int), ("composition", RimeComposition),
                ("menu", RimeMenu), ("commit_text_preview", c_char_p),
                ("select_labels", POINTER(c_char_p))]


class RimeCommit(Structure):
    _fields_ = [("data_size", c_int), ("text", c_char_p)]


class RimeStatus(Structure):
    _fields_ = [("data_size", c_int), ("schema_id", c_char_p), ("schema_name", c_char_p),
                ("is_disabled", Bool), ("is_composing", Bool), ("is_ascii_mode", Bool),
                ("is_full_shape", Bool), ("is_simplified", Bool),
                ("is_traditional", Bool), ("is_ascii_punct", Bool)]


def _init(struct):
    struct.data_size = ctypes.sizeof(struct) - ctypes.sizeof(c_int)
    return struct


class Rime:
    def __init__(self, user_dir, log_dir=None, shared_dir=None, rime_dir=None,
                 app_name=b"rime.dshbench"):
        self.rime_dir = rime_dir or RIME_DIR
        self.dll = ctypes.CDLL(os.path.join(self.rime_dir, "rime.dll"))
        self._bind()
        self.user_dir = os.path.abspath(user_dir)
        self.log_dir = os.path.abspath(log_dir or os.path.join(REPO_ROOT, "logs"))
        os.makedirs(self.log_dir, exist_ok=True)
        self.shared_dir = shared_dir or os.path.join(self.rime_dir, "data")
        t = _init(RimeTraits())
        self._keep = [os.fsencode(self.shared_dir), os.fsencode(self.user_dir),
                      b"weasel", b"rime.weasel", b"0.18.0", app_name,
                      os.fsencode(self.log_dir)]
        t.shared_data_dir = self._keep[0]
        t.user_data_dir = self._keep[1]
        t.distribution_name = self._keep[2]
        t.distribution_code_name = self._keep[3]
        t.distribution_version = self._keep[4]
        t.app_name = self._keep[5]
        t.log_dir = self._keep[6]
        t.prebuilt_data_dir = self._keep[0]
        t.min_log_level = 2
        self.traits = t
        self.dll.RimeSetup(byref(t))
        self.dll.RimeInitialize(byref(t))
        self.dll.RimeStartMaintenance.argtypes = [Bool]
        self.dll.RimeStartMaintenance.restype = Bool
        if self.dll.RimeStartMaintenance(1):
            self.dll.RimeJoinMaintenanceThread()
        self.session = self.dll.RimeCreateSession()
        if not self.session:
            raise RuntimeError("RimeCreateSession failed")

    def _bind(self):
        d = self.dll
        d.RimeSetup.argtypes = [POINTER(RimeTraits)]
        d.RimeInitialize.argtypes = [POINTER(RimeTraits)]
        d.RimeFinalize.argtypes = []
        d.RimeJoinMaintenanceThread.argtypes = []
        d.RimeCreateSession.restype = RimeSessionId
        d.RimeDestroySession.argtypes = [RimeSessionId]
        d.RimeSelectSchema.argtypes = [RimeSessionId, c_char_p]
        d.RimeSelectSchema.restype = Bool
        d.RimeGetCurrentSchema.argtypes = [RimeSessionId, c_char_p, c_size_t]
        d.RimeGetCurrentSchema.restype = Bool
        d.RimeProcessKey.argtypes = [RimeSessionId, c_int, c_int]
        d.RimeProcessKey.restype = Bool
        d.RimeGetCommit.argtypes = [RimeSessionId, POINTER(RimeCommit)]
        d.RimeGetCommit.restype = Bool
        d.RimeFreeCommit.argtypes = [POINTER(RimeCommit)]
        d.RimeGetContext.argtypes = [RimeSessionId, POINTER(RimeContext)]
        d.RimeGetContext.restype = Bool
        d.RimeFreeContext.argtypes = [POINTER(RimeContext)]
        d.RimeGetStatus.argtypes = [RimeSessionId, POINTER(RimeStatus)]
        d.RimeGetStatus.restype = Bool
        d.RimeFreeStatus.argtypes = [POINTER(RimeStatus)]
        d.RimeSetOption.argtypes = [RimeSessionId, c_char_p, Bool]
        d.RimeSetOption.restype = Bool
        d.RimeGetOption.argtypes = [RimeSessionId, c_char_p, POINTER(Bool)]
        d.RimeGetOption.restype = Bool
        d.RimeClearComposition.argtypes = [RimeSessionId]
        d.RimeClearComposition.restype = Bool

    # ---- primitives ----
    def select(self, schema):
        ok = self.dll.RimeSelectSchema(self.session, schema.encode("utf-8"))
        return bool(ok)

    def schema(self):
        buf = ctypes.create_string_buffer(256)
        if self.dll.RimeGetCurrentSchema(self.session, buf, 256):
            return buf.value.decode("utf-8", "replace")
        return ""

    def set_option(self, name, value):
        return bool(self.dll.RimeSetOption(self.session, name.encode(), 1 if value else 0))

    def get_option(self, name):
        v = Bool()
        if self.dll.RimeGetOption(self.session, name.encode(), byref(v)):
            return bool(v.value)
        return None

    def key(self, keycode, mask=0):
        """Returns handled bool."""
        return bool(self.dll.RimeProcessKey(self.session, keycode, mask))

    def commit(self):
        c = _init(RimeCommit())
        if self.dll.RimeGetCommit(self.session, byref(c)) and c.text:
            text = c.text.decode("utf-8", "replace")
            self.dll.RimeFreeCommit(byref(c))
            return text
        return ""

    def context(self):
        ctx = _init(RimeContext())
        out = {"preedit": "", "candidates": [], "preview": ""}
        if self.dll.RimeGetContext(self.session, byref(ctx)):
            comp = ctx.composition
            out["preedit"] = comp.preedit.decode("utf-8", "replace") if comp.preedit else ""
            out["cursor"] = comp.cursor_pos
            out["length"] = comp.length
            menu = ctx.menu
            for i in range(menu.num_candidates):
                cand = menu.candidates[i]
                out["candidates"].append({
                    "text": cand.text.decode("utf-8", "replace") if cand.text else "",
                    "comment": cand.comment.decode("utf-8", "replace") if cand.comment else "",
                })
            out["preview"] = ctx.commit_text_preview.decode("utf-8", "replace") if ctx.commit_text_preview else ""
            out["page_size"] = menu.page_size
            out["page_no"] = menu.page_no
            out["highlighted"] = menu.highlighted_candidate_index
            out["is_last_page"] = bool(menu.is_last_page)
            self.dll.RimeFreeContext(byref(ctx))
        return out

    def status(self):
        st = _init(RimeStatus())
        out = {}
        if self.dll.RimeGetStatus(self.session, byref(st)):
            out = {
                "schema_id": st.schema_id.decode("utf-8", "replace") if st.schema_id else "",
                "schema_name": st.schema_name.decode("utf-8", "replace") if st.schema_name else "",
                "is_disabled": bool(st.is_disabled),
                "is_composing": bool(st.is_composing),
                "is_ascii_mode": bool(st.is_ascii_mode),
                "is_full_shape": bool(st.is_full_shape),
                "is_simplified": bool(st.is_simplified),
                "is_traditional": bool(st.is_traditional),
                "is_ascii_punct": bool(st.is_ascii_punct),
            }
            self.dll.RimeFreeStatus(byref(st))
        return out

    def close(self):
        try:
            if self.session:
                self.dll.RimeDestroySession(self.session)
                self.session = 0
            self.dll.RimeFinalize()
        except Exception:
            pass


# ---- key helpers ----
SHIFT_L = 0xFFE1
SHIFT_R = 0xFFE2
CTRL_L = 0xFFE3
SHIFT_MASK = 1 << 0
CONTROL_MASK = 1 << 2
RELEASE_MASK = 1 << 30

KEY_NAMES = {"shift": SHIFT_L, "shift_r": SHIFT_R, "space": 0x20, "enter": 0xFF0D,
             "esc": 0xFF1B, "backspace": 0xFF08, "tab": 0xFF09,
             "left": 0xFF51, "up": 0xFF52, "right": 0xFF53, "down": 0xFF54,
             "page_up": 0xFF55, "page_down": 0xFF56, "home": 0xFF50, "end": 0xFF57,
             "delete": 0xFFFF, "comma": 0x2C, "period": 0x2E, "semicolon": 0x3B,
             "apostrophe": 0x27, "minus": 0x2D, "equal": 0x3D, "slash": 0x2F,
             "bracketleft": 0x5B, "bracketright": 0x5D, "backslash": 0x5C}


def tokenize(text):
    """Mini DSL: plain chars are typed; {name} sends a key; <shift> etc not used."""
    i = 0
    while i < len(text):
        ch = text[i]
        if ch == "{":
            j = text.index("}", i)
            yield ("key", text[i + 1:j])
            i = j + 1
        else:
            yield ("char", ch)
            i += 1


class Runner:
    """Feeds a key script through a Rime session and records observable events."""

    def __init__(self, rime, schema="luna_pinyin_simp"):
        self.r = rime
        self.events = []
        self.typed_through = ""
        self.composed = ""
        self.schema_ok = rime.select(schema)

    def send_keycode(self, keycode, mask=0, label=None):
        handled = self.r.key(keycode, mask)
        commit = self.r.commit()
        if commit:
            self.composed += commit
            self.events.append({"t": "commit", "text": commit})
        if not handled and (32 <= keycode < 127) and not (mask & (SHIFT_MASK | CONTROL_MASK | RELEASE_MASK)):
            c = chr(keycode)
            self.typed_through += c
            self.events.append({"t": "through", "ch": c})
        return handled

    def char(self, ch):
        # ASCII printable: use base key + shift mask for uppercase / shifted symbols
        if ch.isalpha():
            code = ord(ch.lower())
            mask = SHIFT_MASK if ch.isupper() else 0
        elif 32 <= ord(ch) < 127:
            code = ord(ch)
            mask = 0
        else:
            raise ValueError(f"non-ascii char {ch!r} needs explicit keycode")
        return self.send_keycode(code, mask)

    def token(self, label):
        l = label.lower()
        if l in ("shift", "lshift"):
            self.r.key(SHIFT_L, SHIFT_MASK)
            self.r.key(SHIFT_L, SHIFT_MASK | RELEASE_MASK)
            # shift itself should not produce commit
            return
        if l in ("rshift", "shift_r"):
            self.r.key(SHIFT_R, SHIFT_MASK)
            self.r.key(SHIFT_R, SHIFT_MASK | RELEASE_MASK)
            return
        if l == "space":
            return self.send_keycode(0x20)
        if l == "enter":
            return self.send_keycode(0xFF0D)
        if l == "esc":
            return self.send_keycode(0xFF1B)
        if l == "backspace":
            return self.send_keycode(0xFF08)
        if l in KEY_NAMES:
            return self.send_keycode(KEY_NAMES[l])
        if l.startswith("page") or l.startswith("digit"):
            # e.g. "2" -> select candidate
            pass
        if len(label) == 1:
            return self.char(label)
        if l.startswith("cand") and l[4:].isdigit():
            # candidate selection digit with no modifiers
            return self.send_keycode(ord(l[4:]))
        raise ValueError(f"unknown token {{{label}}}")

    def run(self, script):
        for kind, val in tokenize(script):
            if kind == "char":
                self.char(val)
            else:
                self.token(val)
        return self

    def feed(self, text):
        """Send a raw string through RimeProcessKey one char at a time."""
        for c in text:
            self.send_keycode(ord(c))
        return self


def main():
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--user-dir",
                    default=os.path.join(os.environ.get("APPDATA", ""), "Rime"),
                    help="Rime user dir (prefer an isolated copy for experiments)")
    ap.add_argument("--rime-dir", default=None,
                    help="Weasel install dir containing rime.dll; auto-detected if omitted")
    ap.add_argument("--schema", default="luna_pinyin_simp")
    ap.add_argument("--script", default="")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()
    r = Rime(args.user_dir, rime_dir=args.rime_dir)
    print("schema after init:", r.schema())
    if not r.select(args.schema):
        print("select schema failed")
    print("schema selected:", r.schema(), "status:", json.dumps(r.status(), ensure_ascii=False))
    if args.script:
        run = Runner(r, args.schema)
        run.run(args.script)
    r.close()


if __name__ == "__main__":
    main()
