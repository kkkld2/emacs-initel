;;; -*- lexical-binding: t; -*-
(require 'package)
(setq package-archives
      '(("gnu"    . "https://elpa.gnu.org/packages/")
        ("nongnu" . "https://elpa.nongnu.org/nongnu/")
        ("melpa"  . "https://melpa.org/packages/")))
(package-initialize)

;; 从桌面/终端启动时 Emacs 的 PATH 常常不含 ~/.local/bin（hermes、translator 都在那里），
;; 补进去，否则 agent-shell 启动时会报 Executable "translator" not found
(let ((local-bin (expand-file-name "~/.local/bin")))
  (add-to-list 'exec-path local-bin)
  (setenv "PATH" (concat local-bin ":" (getenv "PATH"))))

;; custom.el: 存放 Emacs customize 自动写入的内容，避免污染 init.el
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror 'no-message)

;;~和＃x#文件存放在 ~/.emacs.d/backup 和 auto-saved 中 防止污染目录
(let ((backup-dir (expand-file-name "backups/" user-emacs-directory)))
  (make-directory backup-dir t)
  (setq backup-directory-alist `(("." . ,backup-dir))
		make-backup-files t
		version-control t
		kept-new-versions 5
		kept-old-versions 2
		delete-old-versions t))

(let ((autosave-dir (expand-file-name "auto-saves/" user-emacs-directory)))
  (make-directory autosave-dir t)
  (setq auto-save-file-name-transforms
		`((".*" ,autosave-dir t))
		auto-save-default t))

;; 1. 去掉顶部工具栏与菜单栏（防范 TUI/GUI 兼容性报错）
(when (fboundp 'tool-bar-mode)
  (tool-bar-mode -1))          ; 关闭图标工具栏
(menu-bar-mode -1)             ; 关闭顶部文字菜单栏（File, Edit...）
(when (fboundp 'scroll-bar-mode)
  (scroll-bar-mode -1))        ; 顺便关闭右侧滚动条，保持界面极简
(global-visual-line-mode 1)    ;自动换行
(setq ring-bell-function 'ignore) ;关闭蜂鸣
;; 2. 仅在代码文件中显示行号和高亮当前行（prog-mode 钩子）
;; 这样只对 C、Python、Shell 等代码生效，不会污染 Dired 文件树或终端 Buffer
(add-hook 'prog-mode-hook
		  (lambda ()
			(display-line-numbers-mode 1)
			(hs-minor-mode 1))) ;C-c @ C-c 折叠 C-M-h 折叠全部 C-s 展开

;; 3. 开启全局语法高亮
(global-font-lock-mode 1)      ; 现代 Emacs 默认已开启，显式声明确保生效
(global-auto-revert-mode 1)    ;自动重载外部修改文件
(show-paren-mode 1)            ;高亮匹配括号
(delete-selection-mode 1)      ;选中文本直接输入替换

;;字体大小 GUI
(add-to-list 'default-frame-alist
             '(font . "Sarasa Mono SC-14:weight=semibold"))

;; fido-mode: ido 风格的全场景补全（C-x b / C-x C-f / M-x 等通用选择）
(fido-vertical-mode 1)                          ; 候选列表竖排显示，一眼看全
(setq max-mini-window-height 0.2)               ; minibuffer 高度上限 25%→40%，列表放得下

;;开启 xclip 剪贴板支持
(xclip-mode 1)

;; git 操作：magit（C-x g 打开仓库状态页）
(use-package magit
  :ensure t)

;;多光标
(use-package multiple-cursors :ensure t)
(global-set-key (kbd "C-c C-l") 'mc/edit-lines)
(global-set-key (kbd "C-c C-n") 'mc/mark-next-like-this)
(global-set-key (kbd "C-c C-p") 'mc/mark-previous-like-this)
(global-set-key (kbd "C-c C-a") 'mc/mark-all-like-this)

;;tabs 缩进设定
(setq-default tab-width 4)
(setq-default indent-tabs-mode t)
(setq-default c-basic-offset 4)

;;(add-to-list 'load-path "~/.emacs.d/themes/")
;;(add-to-list 'custom-theme-load-path "~/.emacs.d/themes/")

;;(setq base16-theme-256-color-source 'colors)
(load-theme 'jbeans t)

;;开屏

(use-package dashboard
  :ensure t
  :init
  (setq dashboard-projects-backend 'project-el)
  (setq org-agenda-files '("/home/takuya/Documents/my_notes/TODO.org"))
  :config
  (setq dashboard-startup-banner "/home/takuya/Pictures/backgroud/tux.png")
  (setq dashboard-items '((recents  . 5)
						  (agenda   . 5)
						  (projects . 5)))
  (dashboard-setup-startup-hook))						

;; 注释变成斜体
;;(set-face-attribute 'font-lock-comment-face nil :slant 'italic)
;;(put 'set-goal-column 'disabled nil)
;; c-x c-q 快速目录改名
(with-eval-after-load 'dired
  (define-key dired-mode-map (kbd "C-x C-q") 'wdired-change-to-wdired-mode))

;;簡單快速補全
(global-set-key (kbd "M-/") 'hippie-expand)

  ;; RSS 阅读：elfeed
(use-package elfeed
  :ensure t
  :bind ("C-c r" . elfeed)            
  :config
  (setq elfeed-feeds
        '("https://planet.emacslife.com/atom.xml"
          ("https://news.ycombinator.com/rss" hacker news)
          ("https://hnrss.org/newest?points=100" hn)
          ("https://hnrss.org/ask" hn ask)
          ("https://hnrss.org/show" hn show))))

;; hermes agent 支持
(require 'package)
(package-initialize)
(unless (package-installed-p 'agent-shell)
  (package-refresh-contents)
  (package-install 'agent-shell))
(require 'agent-shell)

;; 第二个 Hermes 实例：translator profile（与 default 同时开）
;; 用法：M-x agent-shell → 选 "Hermes"（default）或 "Hermes (translator)"
(defun my/hermes-translator-make-agent-config ()
  "Hermes agent running against the `translator' profile."
  (let ((config (agent-shell-hermes-make-agent-config)))
    (setf (alist-get :identifier config) 'hermes-translator)
    (setf (alist-get :mode-line-name config) "Hermes (translator)")
    (setf (alist-get :buffer-name config) "Hermes Translator")
    (setf (alist-get :client-maker config)
          (lambda (buffer)
            (agent-shell--make-acp-client
             :command "translator"          ; = hermes -p translator
             :command-params '("acp")
             :context-buffer buffer)))
    config))
(add-to-list 'agent-shell-agent-configs #'my/hermes-translator-make-agent-config)
