// RimeHint - a small, non-activating hint bar for Weasel (小狼毫) on Windows.
// It follows the visible WeaselPanel candidate window and never takes keyboard
// focus away from the application being typed into.
// Build: csc /target:winexe /optimize+ /codepage:65001 /r:System.Windows.Forms.dll /r:System.Drawing.dll RimeHint.cs
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.IO.Pipes;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

namespace RimeHint
{
    static class Program
    {
        [DllImport("user32.dll")]
        private static extern bool SetProcessDPIAware();

        private const string ControlPipe = "RimeHint_Control";

        private static bool SendControl(string command)
        {
            try
            {
                using (NamedPipeClientStream pipe = new NamedPipeClientStream(".", ControlPipe, PipeDirection.InOut))
                {
                    pipe.Connect(600);
                    using (StreamWriter sw = new StreamWriter(pipe, new UTF8Encoding(false), 1024, true))
                    using (StreamReader sr = new StreamReader(pipe, Encoding.UTF8, false, 1024, true))
                    {
                        sw.AutoFlush = true;
                        sw.WriteLine(command);
                        sr.ReadLine();
                    }
                    return true;
                }
            }
            catch { return false; }
        }

        [STAThread]
        static int Main(string[] args)
        {
            string initial = args.Length > 0 ? string.Join(" ", args).Trim().ToLowerInvariant() : null;
            if (initial != null && SendControl(initial)) return 0;
            bool createdNew;
            using (EventWaitHandle showEvent = new EventWaitHandle(false, EventResetMode.AutoReset, "Local\\RimeHint_ShowEvent", out createdNew))
            {
                if (initial == null && !createdNew)
                {
                    // A second launch means "show the hint bar again". Signal the running
                    // instance through a named event (works even while its window is hidden).
                    try { showEvent.Set(); } catch { }
                    return 0;
                }
                if (!createdNew)
                {
                    // An instance is just starting; wait briefly for its control pipe.
                    for (int i = 0; i < 12; i++)
                    {
                        Thread.Sleep(150);
                        if (SendControl(initial)) return 0;
                    }
                    return 1;
                }
                try { SetProcessDPIAware(); } catch { }
                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);
                Application.Run(new HintContext(showEvent, initial));
            }
            return 0;
        }
    }

    static class Native
    {
        [StructLayout(LayoutKind.Sequential)]
        public struct RECT { public int Left, Top, Right, Bottom; }

        [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        public static extern IntPtr FindWindow(string lpClassName, string lpWindowName);
        [DllImport("user32.dll")]
        public static extern bool IsWindowVisible(IntPtr hWnd);
        [DllImport("user32.dll")]
        public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        public static extern uint RegisterWindowMessage(string lpString);
        [DllImport("user32.dll")]
        public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

        [DllImport("user32.dll")]
        public static extern IntPtr GetForegroundWindow();

        public static readonly IntPtr HWND_TOPMOST = new IntPtr(-1);
        public static readonly IntPtr HWND_NOTOPMOST = new IntPtr(-2);
        public static readonly uint WM_RIMEHINT_SHOW = RegisterWindowMessage("RimeHint_ShowBar");
        public const uint SWP_NOACTIVATE = 0x0010;
        public const uint SWP_SHOWWINDOW = 0x0040;
        public const uint SWP_NOSIZE = 0x0001;
        public const uint SWP_NOMOVE = 0x0002;
        public const uint SWP_NOZORDER = 0x0004;
        public const uint SWP_NOOWNERZORDER = 0x0200;
    }

    class HintForm : Form
    {
        public const string StateExpanded = "expanded";
        public const string StateCollapsed = "collapsed";
        public const string StateHidden = "hidden";

        private string state = StateExpanded;
        private readonly Font tipFont = new Font("Microsoft YaHei UI", 9f, FontStyle.Regular, GraphicsUnit.Point);
        private readonly Font btnFont = new Font("Microsoft YaHei UI", 8.5f, FontStyle.Regular, GraphicsUnit.Point);
        private readonly Font collapsedFont = new Font("Microsoft YaHei UI", 8.5f, FontStyle.Bold, GraphicsUnit.Point);
        private string tipText = "";
        private string btn1Text = "";
        private Rectangle textRect, btn1Rect, btn2Rect;
        private int hover;
        private readonly Color bg = Color.FromArgb(250, 251, 253);
        private readonly Color border = Color.FromArgb(197, 208, 222);
        private readonly Color textColor = Color.FromArgb(38, 50, 56);
        private readonly Color accent = Color.FromArgb(46, 125, 210);
        private readonly Color btnBg = Color.FromArgb(231, 241, 255);
        private readonly Color btnHover = Color.FromArgb(214, 231, 255);
        private readonly Color btnText = Color.FromArgb(21, 88, 166);
        private readonly Color hideBg = Color.FromArgb(240, 243, 247);
        private readonly Color hideHover = Color.FromArgb(228, 232, 238);
        private readonly Color hideText = Color.FromArgb(85, 96, 110);
        private const int Radius = 8;

        public event Action ExpandCollapseClicked;
        public event Action HideClicked;
        public event Action ShowRequested;

        public HintForm()
        {
            FormBorderStyle = FormBorderStyle.None;
            ShowInTaskbar = false;
            StartPosition = FormStartPosition.Manual;
            TopMost = true;
            BackColor = bg;
            DoubleBuffered = true;
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer, true);
            base.Text = "RimeHint";
            UpdateLayout();
        }

        protected override bool ShowWithoutActivation { get { return true; } }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == (int)Native.WM_RIMEHINT_SHOW)
            {
                Action h = ShowRequested;
                if (h != null) h();
                return;
            }
            base.WndProc(ref m);
        }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= 0x08000000; // WS_EX_NOACTIVATE
                cp.ExStyle |= 0x00000080; // WS_EX_TOOLWINDOW
                return cp;
            }
        }

        public string State { get { return state; } }

        public void SetState(string newState)
        {
            if (newState != StateExpanded && newState != StateCollapsed && newState != StateHidden)
                newState = StateExpanded;
            if (state == newState) return;
            state = newState;
            hover = 0;
            UpdateLayout();
            Invalidate();
        }

        private void UpdateLayout()
        {
            if (state == StateCollapsed)
            {
                tipText = "操作提示";
                btn1Text = "展开";
            }
            else
            {
                tipText = "Tab / Shift+Tab 移动高亮  ·  空格 确认  ·  Ctrl+C 下一页  ·  Ctrl+A 上一页";
                btn1Text = "收起";
            }
            btn1Text = btn1Text ?? "";
            string btn2Text = "隐藏";
            Font tf = state == StateCollapsed ? collapsedFont : tipFont;
            int padX = 10, gap = 6;
            int wText = TextRenderer.MeasureText(tipText, tf, new Size(2000, 100), TextFormatFlags.NoPadding).Width;
            int wBtn1 = Math.Max(38, TextRenderer.MeasureText(btn1Text, btnFont, new Size(500, 100), TextFormatFlags.NoPadding).Width + 18);
            int wBtn2 = Math.Max(38, TextRenderer.MeasureText(btn2Text, btnFont, new Size(500, 100), TextFormatFlags.NoPadding).Width + 18);
            int h = state == StateCollapsed ? 30 : 34;
            int x = padX;
            textRect = new Rectangle(x, 0, wText + 2, h);
            x += wText + 2 + 12;
            int bh = 24;
            btn1Rect = new Rectangle(x, (h - bh) / 2, wBtn1, bh);
            x += wBtn1 + gap;
            btn2Rect = new Rectangle(x, (h - bh) / 2, wBtn2, bh);
            x += wBtn2 + 8;
            // Swallow layout events while the control is being constructed.
            try
            {
                Size = new Size(x, h);
            }
            catch { }
        }

        public void MoveAndShow(int x, int y, int w, int h)
        {
            bool firstShow = !Visible;
            if (firstShow)
            {
                Bounds = new Rectangle(x, y, w, h);
                Show();
            }
            if (firstShow)
            {
                // Because the handle was created before Application.Run (so a hidden bar can still
                // receive the single-instance "show again" broadcast), a lone HWND_TOPMOST call
                // right after Show() can be ignored on a never-activated WS_EX_NOACTIVATE window.
                // Cycling NOTOPMOST -> TOPMOST once reliably puts it in the topmost band; later
                // ticks only update its position. Verified with real typing + mouse clicks.
                Native.SetWindowPos(Handle, Native.HWND_NOTOPMOST, 0, 0, 0, 0,
                    Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE | Native.SWP_NOOWNERZORDER | Native.SWP_SHOWWINDOW);
                Native.SetWindowPos(Handle, Native.HWND_TOPMOST, x, y, w, h,
                    Native.SWP_NOACTIVATE | Native.SWP_NOOWNERZORDER | Native.SWP_SHOWWINDOW);
            }
            else
            {
                Native.SetWindowPos(Handle, Native.HWND_TOPMOST, x, y, w, h,
                    Native.SWP_NOACTIVATE | Native.SWP_NOOWNERZORDER | Native.SWP_SHOWWINDOW);
            }
        }

        protected override void OnResize(EventArgs e)
        {
            base.OnResize(e);
            Invalidate();
        }

        public static GraphicsPath Rounded(Rectangle r, int radius)
        {
            int d = radius * 2;
            GraphicsPath p = new GraphicsPath();
            if (r.Width <= d || r.Height <= d)
            {
                p.AddRectangle(r);
                return p;
            }
            p.AddArc(r.X, r.Y, d, d, 180, 90);
            p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            p.CloseFigure();
            return p;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            Rectangle full = new Rectangle(0, 0, Width - 1, Height - 1);
            using (GraphicsPath path = Rounded(full, Radius))
            using (SolidBrush fill = new SolidBrush(bg))
            using (Pen pen = new Pen(border, 1f))
            {
                g.FillPath(fill, path);
                g.DrawPath(pen, path);
            }
            // small accent pill
            Rectangle accentRect = new Rectangle(6, (Height - 12) / 2, 3, 12);
            using (SolidBrush b = new SolidBrush(accent))
            {
                using (GraphicsPath ap = Rounded(accentRect, 2)) g.FillPath(b, ap);
            }
            Font tf = state == StateCollapsed ? collapsedFont : tipFont;
            Color tc = state == StateCollapsed ? btnText : textColor;
            TextRenderer.DrawText(g, tipText, tf, textRect, tc,
                TextFormatFlags.VerticalCenter | TextFormatFlags.Left | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            DrawButton(g, btn1Rect, btn1Text, hover == 1, true);
            DrawButton(g, btn2Rect, "隐藏", hover == 2, false);
        }

        private void DrawButton(Graphics g, Rectangle r, string label, bool isHover, bool primary)
        {
            using (GraphicsPath path = Rounded(r, 6))
            using (SolidBrush b = new SolidBrush(primary ? (isHover ? btnHover : btnBg) : (isHover ? hideHover : hideBg)))
            {
                g.FillPath(b, path);
            }
            if (primary)
            {
                using (Pen p = new Pen(Color.FromArgb(185, 213, 255), 1f))
                using (GraphicsPath path = Rounded(r, 6))
                    g.DrawPath(p, path);
            }
            TextRenderer.DrawText(g, label, btnFont, r, primary ? btnText : hideText,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            base.OnMouseMove(e);
            int nh = 0;
            if (btn1Rect.Contains(e.Location)) nh = 1;
            else if (btn2Rect.Contains(e.Location)) nh = 2;
            if (nh != hover)
            {
                hover = nh;
                Invalidate();
            }
            Cursor = nh == 0 ? Cursors.Default : Cursors.Hand;
        }

        protected override void OnMouseLeave(EventArgs e)
        {
            base.OnMouseLeave(e);
            if (hover != 0)
            {
                hover = 0;
                Invalidate();
            }
            Cursor = Cursors.Default;
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button != MouseButtons.Left) return;
            if (btn1Rect.Contains(e.Location))
            {
                Action h = ExpandCollapseClicked;
                if (h != null) h();
            }
            else if (btn2Rect.Contains(e.Location))
            {
                Action h = HideClicked;
                if (h != null) h();
            }
        }
    }

    /// <summary>Small always-on-top chip that tells the user whether the next key will be Chinese or English.</summary>
    class ModeBadgeForm : Form
    {
        public const int BadgeWidth = 50;
        public const int BadgeHeight = 36;
        private bool asciiMode;
        private readonly Font font = new Font("Microsoft YaHei UI", 11f, FontStyle.Bold, GraphicsUnit.Point);

        public ModeBadgeForm()
        {
            FormBorderStyle = FormBorderStyle.None;
            ShowInTaskbar = false;
            StartPosition = FormStartPosition.Manual;
            TopMost = true;
            BackColor = Color.FromArgb(231, 243, 255);
            Size = new Size(BadgeWidth, BadgeHeight);
        }

        protected override bool ShowWithoutActivation { get { return true; } }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= 0x08000000; // WS_EX_NOACTIVATE
                cp.ExStyle |= 0x00000080; // WS_EX_TOOLWINDOW
                return cp;
            }
        }

        public void SetAscii(bool a)
        {
            if (asciiMode == a) return;
            asciiMode = a;
            BackColor = asciiMode ? Color.FromArgb(255, 240, 224) : Color.FromArgb(231, 243, 255);
            Invalidate();
        }

        public void PlaceAndShow(int x, int y)
        {
            bool wasVisible = Visible;
            if (!wasVisible)
            {
                Bounds = new Rectangle(x, y, BadgeWidth, BadgeHeight);
                Show();
                Native.SetWindowPos(Handle, Native.HWND_NOTOPMOST, 0, 0, 0, 0,
                    Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE | Native.SWP_NOOWNERZORDER | Native.SWP_SHOWWINDOW);
            }
            Native.SetWindowPos(Handle, Native.HWND_TOPMOST, x, y, BadgeWidth, BadgeHeight,
                Native.SWP_NOACTIVATE | Native.SWP_NOOWNERZORDER | Native.SWP_SHOWWINDOW);
        }

        public void HideBadge()
        {
            if (Visible) Hide();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            Rectangle full = new Rectangle(0, 0, Width - 1, Height - 1);
            Color fill = asciiMode ? Color.FromArgb(255, 240, 224) : Color.FromArgb(231, 243, 255);
            Color border = asciiMode ? Color.FromArgb(232, 160, 84) : Color.FromArgb(118, 172, 228);
            Color text = asciiMode ? Color.FromArgb(166, 73, 8) : Color.FromArgb(20, 92, 164);
            using (GraphicsPath path = HintForm.Rounded(full, 9))
            using (SolidBrush b = new SolidBrush(fill))
            using (Pen p = new Pen(border, 1.6f))
            {
                g.FillPath(b, path);
                g.DrawPath(p, path);
            }
            TextRenderer.DrawText(g, asciiMode ? "英" : "中", font, full, text,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
        }
    }

    class SettingsForm : Form
    {
        private readonly RadioButton rbExpanded, rbCollapsed, rbHidden;
        private readonly CheckBox cbMode, cbAuto;
        public string SelectedState;
        public bool ModeIndicator;
        public bool AutoStart;

        public SettingsForm(string currentState, bool modeIndicator, bool autoStart)
        {
            Text = "小狼毫操作提示 · 设置";
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            MinimizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            AutoScaleMode = AutoScaleMode.None;
            Font = new Font("Microsoft YaHei UI", 10f, FontStyle.Regular, GraphicsUnit.Point);
            ClientSize = new Size(680, 410);
            TopMost = true;

            Label title = new Label();
            title.Text = "输入时显示操作提示";
            title.Font = new Font(Font, FontStyle.Bold);
            title.SetBounds(28, 22, 600, 34);
            Controls.Add(title);

            rbExpanded = new RadioButton();
            rbExpanded.Text = "展开显示：显示完整按键提示";
            rbExpanded.SetBounds(44, 68, 600, 34);
            Controls.Add(rbExpanded);
            rbCollapsed = new RadioButton();
            rbCollapsed.Text = "收起为小条：只保留「操作提示」小条，可随时展开";
            rbCollapsed.SetBounds(44, 112, 620, 34);
            Controls.Add(rbCollapsed);
            rbHidden = new RadioButton();
            rbHidden.Text = "隐藏提示条（仍可从托盘图标或 API 重新打开）";
            rbHidden.SetBounds(44, 156, 620, 34);
            Controls.Add(rbHidden);
            if (currentState == HintForm.StateCollapsed) rbCollapsed.Checked = true;
            else if (currentState == HintForm.StateHidden) rbHidden.Checked = true;
            else rbExpanded.Checked = true;

            cbMode = new CheckBox();
            cbMode.Text = "显示中 / 英输入模式指示（可选，默认关闭；任务栏图标已有中/英）";
            cbMode.SetBounds(28, 222, 640, 34);
            cbMode.Checked = modeIndicator;
            Controls.Add(cbMode);
            cbAuto = new CheckBox();
            cbAuto.Text = "开机自动启动 RimeHint";
            cbAuto.SetBounds(28, 268, 600, 34);
            cbAuto.Checked = autoStart;
            Controls.Add(cbAuto);

            Button ok = new Button();
            ok.Text = "确定";
            ok.SetBounds(446, 342, 92, 38);
            ok.DialogResult = DialogResult.OK;
            Controls.Add(ok);
            Button cancel = new Button();
            cancel.Text = "取消";
            cancel.SetBounds(552, 342, 92, 38);
            cancel.DialogResult = DialogResult.Cancel;
            Controls.Add(cancel);
            AcceptButton = ok;
            CancelButton = cancel;

            FormClosing += delegate(object s, FormClosingEventArgs e)
            {
                if (DialogResult == DialogResult.OK)
                {
                    SelectedState = rbCollapsed.Checked ? HintForm.StateCollapsed : (rbHidden.Checked ? HintForm.StateHidden : HintForm.StateExpanded);
                    ModeIndicator = cbMode.Checked;
                    AutoStart = cbAuto.Checked;
                }
            };
        }
    }

    class HintContext : ApplicationContext
    {
        private const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run";
        private const string RunValue = "RimeHint";
        private const string ControlPipeName = "RimeHint_Control";
        private readonly System.Windows.Forms.Timer timer;
        private readonly HintForm form;
        private readonly ModeBadgeForm badge;
        private readonly NotifyIcon icon;
        private readonly ContextMenuStrip menu;
        private readonly ToolStripMenuItem autoItem;
        private readonly ToolStripMenuItem modeItem;
        private readonly ToolStripMenuItem showItem;
        private readonly EventWaitHandle showEvent;
        private readonly string initialCommand;
        private string state;
        private DateTime previewUntil = DateTime.MinValue;
        private bool hintShownThisComposition;
        private bool asciiMode;
        private DateTime lastShiftToggle = DateTime.MinValue;
        private bool modeIndicatorEnabled;
        private bool settingsOpen;
        private readonly string modeFilePath;
        private bool modeFileOk;
        private int tickCount;

        public HintContext(EventWaitHandle showEvent, string initialCommand)
        {
            this.showEvent = showEvent;
            this.initialCommand = initialCommand;
            modeFilePath = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Rime", "ime_mode.txt");
            state = LoadState();
            modeIndicatorEnabled = LoadModeIndicator();
            form = new HintForm();
            form.SetState(state);
            form.ExpandCollapseClicked += delegate
            {
                SetState(state == HintForm.StateCollapsed ? HintForm.StateExpanded : HintForm.StateCollapsed, false);
            };
            form.HideClicked += delegate
            {
                SetState(HintForm.StateHidden, true);
            };
            form.ShowRequested += delegate { ShowAgain(); };
            badge = new ModeBadgeForm();
            badge.SetAscii(false);
            IntPtr forceHandle = form.Handle; // make the window reachable by the "show again" broadcast

            ToolStripMenuItem settingsItem = new ToolStripMenuItem("提示条设置...");
            settingsItem.Click += delegate { ShowSettings(); };
            showItem = new ToolStripMenuItem("显示操作提示（输入时固定显示）");
            showItem.Font = new Font(showItem.Font, FontStyle.Bold);
            showItem.Click += delegate { SetState(HintForm.StateExpanded, false); ShowPreviewForFeedback(); };
            ToolStripMenuItem collapseItem = new ToolStripMenuItem("收起为小条");
            collapseItem.Click += delegate { SetState(HintForm.StateCollapsed, false); ShowPreviewForFeedback(); };
            ToolStripMenuItem hideItem = new ToolStripMenuItem("隐藏提示条");
            hideItem.Click += delegate { SetState(HintForm.StateHidden, false); };
            modeItem = new ToolStripMenuItem("显示中 / 英输入模式指示");
            modeItem.Click += delegate
            {
                modeIndicatorEnabled = !modeIndicatorEnabled;
                SaveModeIndicator(modeIndicatorEnabled);
                TickNow();
            };
            autoItem = new ToolStripMenuItem("开机自动启动");
            autoItem.Click += delegate
            {
                bool want = !IsAutoStart();
                try { SetAutoStart(want); }
                catch (Exception ex) { icon.ShowBalloonTip(2500, "小狼毫操作提示", "设置开机启动失败：" + ex.Message, ToolTipIcon.Warning); }
            };
            ToolStripMenuItem exitItem = new ToolStripMenuItem("退出");
            exitItem.Click += delegate { ExitApp(); };
            menu = new ContextMenuStrip();
            menu.Items.Add(settingsItem);
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add(showItem);
            menu.Items.Add(collapseItem);
            menu.Items.Add(hideItem);
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add(modeItem);
            menu.Items.Add(autoItem);
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add(exitItem);
            menu.Opening += delegate
            {
                autoItem.Checked = IsAutoStart();
                modeItem.Checked = modeIndicatorEnabled;
                showItem.Checked = state != HintForm.StateHidden;
            };

            icon = new NotifyIcon();
            icon.Icon = SystemIcons.Information;
            icon.Text = "小狼毫操作提示（右键菜单 / 设置）";
            icon.ContextMenuStrip = menu;
            icon.Visible = true;
            icon.MouseClick += delegate(object s, MouseEventArgs e)
            {
                if (e.Button == MouseButtons.Left)
                {
                    SetState(HintForm.StateExpanded, false);
                    icon.ShowBalloonTip(1800, "小狼毫操作提示", "已开启。输入时提示条会固定显示在候选窗下方；右键此图标可进入「提示条设置」，或切换中 / 英输入模式指示。", ToolTipIcon.Info);
                }
            };

            timer = new System.Windows.Forms.Timer();
            timer.Interval = 20;
            timer.Tick += delegate { TickNow(); };
            timer.Start();

            Thread listener = new Thread(ShowListenerLoop);
            listener.IsBackground = true;
            listener.Start();
            Thread pipeThread = new Thread(PipeServerLoop);
            pipeThread.IsBackground = true;
            pipeThread.Start();

            if (!string.IsNullOrEmpty(initialCommand))
            {
                form.BeginInvoke(new Action(delegate { ApplyControlCommand(initialCommand); }));
            }
        }

        private void ShowListenerLoop()
        {
            while (true)
            {
                try { showEvent.WaitOne(); } catch { break; }
                try { form.BeginInvoke(new Action(ShowAgain)); } catch { }
            }
        }

        private void ShowAgain()
        {
            SetState(HintForm.StateExpanded, false);
            ShowPreviewForFeedback();
        }

        private static string StateFile
        {
            get { return Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), "state.txt"); }
        }

        private static string ModeFile
        {
            get { return Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), "mode_indicator.txt"); }
        }

        private static string LoadState()
        {
            foreach (string file in new string[]
            {
                StateFile,
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "RimeHint", "state.txt")
            })
            {
                try
                {
                    if (File.Exists(file))
                    {
                        string s = File.ReadAllText(file).Trim().ToLowerInvariant();
                        if (s == HintForm.StateExpanded || s == HintForm.StateCollapsed || s == HintForm.StateHidden) return s;
                    }
                }
                catch { }
            }
            return HintForm.StateExpanded;
        }

        private static void SaveState(string s)
        {
            string[] files = new string[]
            {
                StateFile,
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "RimeHint", "state.txt")
            };
            foreach (string file in files)
            {
                try
                {
                    Directory.CreateDirectory(Path.GetDirectoryName(file));
                    File.WriteAllText(file, s + "\r\n");
                    return;
                }
                catch { }
            }
        }

        private static bool LoadModeIndicator()
        {
            try
            {
                if (File.Exists(ModeFile))
                {
                    string s = File.ReadAllText(ModeFile).Trim().ToLowerInvariant();
                    if (s == "on" || s == "1" || s == "true") return true;
                }
            }
            catch { }
            // 任务栏/语言栏本身会显示中/英；浮动徽标改为可选，默认不显示。
            return false;
        }

        private static void SaveModeIndicator(bool on)
        {
            try { File.WriteAllText(ModeFile, on ? "on\r\n" : "off\r\n"); } catch { }
        }

        private static bool IsAutoStart()
        {
            try
            {
                using (RegistryKey k = Registry.CurrentUser.OpenSubKey(RunKey))
                {
                    if (k == null) return false;
                    object v = k.GetValue(RunValue);
                    return v != null && v.ToString().Length > 0;
                }
            }
            catch { return false; }
        }

        private static void SetAutoStart(bool on)
        {
            using (RegistryKey k = Registry.CurrentUser.CreateSubKey(RunKey))
            {
                if (on) k.SetValue(RunValue, "\"" + Application.ExecutablePath + "\"");
                else k.DeleteValue(RunValue, false);
            }
        }

        private void SetState(string newState, bool balloonWhenHidden)
        {
            state = newState;
            SaveState(state);
            form.SetState(state);
            TickNow();
            if (state == HintForm.StateHidden)
            {
                if (balloonWhenHidden)
                    icon.ShowBalloonTip(2400, "小狼毫操作提示", "提示条已隐藏。右键托盘里的提示图标 →「显示操作提示」，或用「提示条设置」/ hint.ps1 -Action show 重新打开；中 / 英模式指示仍会显示。", ToolTipIcon.Info);
            }
        }

        private void ShowPreviewForFeedback()
        {
            previewUntil = DateTime.Now.AddSeconds(2.5);
            TickNow();
        }

        private void UpdateBadge(bool panelVisible, Rectangle pr)
        {
            if (!modeIndicatorEnabled || settingsOpen)
            {
                badge.HideBadge();
                return;
            }
            badge.SetAscii(asciiMode);

            Rectangle wa = Screen.PrimaryScreen.WorkingArea;
            Rectangle anchor = wa;
            IntPtr fg = Native.GetForegroundWindow();
            Native.RECT fr;
            if (fg != IntPtr.Zero && Native.GetWindowRect(fg, out fr))
            {
                Rectangle wr = Rectangle.FromLTRB(fr.Left, fr.Top, fr.Right, fr.Bottom);
                if (wr.Width >= 260 && wr.Height >= 180)
                {
                    anchor = wr;
                    wa = Screen.FromRectangle(wr).WorkingArea;
                }
            }
            int x = anchor.Right - ModeBadgeForm.BadgeWidth - 18;
            int y = anchor.Bottom - ModeBadgeForm.BadgeHeight - 22;
            if (panelVisible && !pr.IsEmpty)
            {
                int px = pr.Right + 8;
                if (px + ModeBadgeForm.BadgeWidth <= wa.Right - 6)
                {
                    x = px;
                    y = pr.Top;
                }
            }
            if (x + ModeBadgeForm.BadgeWidth > wa.Right - 4) x = wa.Right - ModeBadgeForm.BadgeWidth - 4;
            if (x < wa.Left + 4) x = wa.Left + 4;
            if (y + ModeBadgeForm.BadgeHeight > wa.Bottom - 4) y = wa.Bottom - ModeBadgeForm.BadgeHeight - 4;
            if (y < wa.Top + 4) y = wa.Top + 4;
            badge.PlaceAndShow(x, y);
        }

        // Weasel 内部的 ascii_mode 由 rime_mode.lua 实时写到 %APPDATA%\Rime\ime_mode.txt。
        // 这里只读这个文件：不安装任何钩子，也不依赖注入键在其它进程里是否可见。
        private void PollRimeMode()
        {
            bool exists = File.Exists(modeFilePath);
            modeFileOk = exists;
            if (!exists) return;
            try
            {
                string v;
                using (FileStream fs = new FileStream(modeFilePath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                using (StreamReader sr = new StreamReader(fs, Encoding.ASCII))
                    v = sr.ReadToEnd().Trim();
                bool en = (v == "en");
                if (en != asciiMode)
                {
                    asciiMode = en;
                    lastShiftToggle = DateTime.Now;
                }
            }
            catch { }
        }

        private void TickNow()
        {
            tickCount++;
            if ((tickCount % 4) == 0) PollRimeMode();
            IntPtr panel = Native.FindWindow("WeaselPanel", null);
            bool panelVisible = panel != IntPtr.Zero && Native.IsWindowVisible(panel);
            Native.RECT r = new Native.RECT();
            Rectangle pr = Rectangle.Empty;
            bool hasPanelRect = false;
            if (panelVisible)
            {
                hasPanelRect = Native.GetWindowRect(panel, out r);
                if (hasPanelRect) pr = Rectangle.FromLTRB(r.Left, r.Top, r.Right, r.Bottom);
            }

            UpdateBadge(panelVisible, pr);

            if (state == HintForm.StateHidden)
            {
                if (form.Visible) form.Hide();
                hintShownThisComposition = false;
                return;
            }
            if (panelVisible && hasPanelRect)
            {
                Rectangle wa = Screen.FromRectangle(pr).WorkingArea;
                int w = form.Width, h = form.Height;
                int x = pr.Left;
                if (x + w > wa.Right - 8) x = wa.Right - w - 8;
                if (x < wa.Left + 8) x = wa.Left + 8;
                int y = pr.Bottom + 6;
                if (y + h > wa.Bottom - 8) y = pr.Top - h - 6;
                if (y < wa.Top + 8) y = wa.Top + 8;
                form.MoveAndShow(x, y, w, h);
                previewUntil = DateTime.MinValue;
                hintShownThisComposition = true;
                return;
            }
            if (hintShownThisComposition)
            {
                // The candidate window closed (composition committed or cancelled).
                hintShownThisComposition = false;
                if (form.Visible) form.Hide();
            }
            if (DateTime.Now < previewUntil)
            {
                Rectangle wa = Screen.PrimaryScreen.WorkingArea;
                int x = wa.Right - form.Width - 24;
                int y = wa.Bottom - form.Height - 24;
                form.MoveAndShow(x, y, form.Width, form.Height);
            }
            else if (form.Visible)
            {
                form.Hide();
            }
        }

        private void ShowSettings()
        {
            if (settingsOpen) return;
            settingsOpen = true;
            try
            {
                using (SettingsForm dlg = new SettingsForm(state, modeIndicatorEnabled, IsAutoStart()))
                {
                    if (dlg.ShowDialog() == DialogResult.OK)
                    {
                        modeIndicatorEnabled = dlg.ModeIndicator;
                        SaveModeIndicator(modeIndicatorEnabled);
                        try { SetAutoStart(dlg.AutoStart); }
                        catch (Exception ex)
                        {
                            icon.ShowBalloonTip(3200, "小狼毫操作提示", "写开机启动项失败：" + ex.Message + "。可改用 hint.ps1 -Action autostart-on（或重新运行 install.ps1）。", ToolTipIcon.Warning);
                        }
                        SetState(dlg.SelectedState, false);
                    }
                }
            }
            finally
            {
                settingsOpen = false;
                TickNow();
            }
        }

        private string ApplyControlCommand(string raw)
        {
            if (raw == null) return "err empty";
            string cmd = raw.Trim().ToLowerInvariant();
            if (cmd == "show" || cmd == "expand" || cmd == "open")
            {
                SetState(HintForm.StateExpanded, false);
                ShowPreviewForFeedback();
                return "ok expanded";
            }
            if (cmd == "collapse")
            {
                SetState(HintForm.StateCollapsed, false);
                ShowPreviewForFeedback();
                return "ok collapsed";
            }
            if (cmd == "hide" || cmd == "close")
            {
                SetState(HintForm.StateHidden, false);
                return "ok hidden";
            }
            if (cmd == "toggle")
            {
                if (state == HintForm.StateHidden)
                {
                    SetState(HintForm.StateExpanded, false);
                    ShowPreviewForFeedback();
                    return "ok expanded";
                }
                SetState(HintForm.StateHidden, false);
                return "ok hidden";
            }
            if (cmd == "mode on" || cmd == "mode-on")
            {
                modeIndicatorEnabled = true;
                SaveModeIndicator(true);
                TickNow();
                return "ok mode_indicator=on";
            }
            if (cmd == "mode off" || cmd == "mode-off")
            {
                modeIndicatorEnabled = false;
                SaveModeIndicator(false);
                TickNow();
                return "ok mode_indicator=off";
            }
            if (cmd == "settings" || cmd == "config")
            {
                form.BeginInvoke(new Action(ShowSettings));
                return "ok settings";
            }
            if (cmd == "exit" || cmd == "quit")
            {
                form.BeginInvoke(new Action(ExitApp));
                return "ok exit";
            }
            if (cmd == "status" || cmd == "state" || cmd == "")
            {
                PollRimeMode();
                return string.Format("state={0}; mode={1}; mode_indicator={2}; mode_source={3}",
                    state, asciiMode ? "en" : "zh", modeIndicatorEnabled ? "on" : "off", modeFileOk ? "rime" : "missing");
            }
            return "err unknown command: " + cmd;
        }

        private void PipeServerLoop()
        {
            while (true)
            {
                try
                {
                    using (NamedPipeServerStream pipe = new NamedPipeServerStream(ControlPipeName, PipeDirection.InOut, 1, PipeTransmissionMode.Byte, PipeOptions.None))
                    {
                        pipe.WaitForConnection();
                        string cmd;
                        using (StreamReader sr = new StreamReader(pipe, Encoding.UTF8, false, 1024, true))
                        using (StreamWriter sw = new StreamWriter(pipe, new UTF8Encoding(false), 1024, true))
                        {
                            sw.AutoFlush = true;
                            cmd = sr.ReadLine();
                            string resp;
                            try { resp = (string)form.Invoke(new Func<string, string>(ApplyControlCommand), cmd); }
                            catch (Exception ex) { resp = "err " + ex.Message; }
                            sw.WriteLine(resp ?? "");
                        }
                    }
                }
                catch { Thread.Sleep(80); }
            }
        }

        private void ExitApp()
        {
            timer.Stop();
            try { badge.HideBadge(); badge.Close(); badge.Dispose(); } catch { }
            try { icon.Visible = false; icon.Dispose(); } catch { }
            try { form.Close(); form.Dispose(); } catch { }
            ExitThread();
        }
    }
}
