;;; init-core.el --- ほかの設定が前提とする設定 -*- lexical-binding: t; -*-


;;; Commentary:
;;

(require 'init-paths)

;;; Code:

;; Flymakeはprojectのコードを実行しうるので、開発用のdirectoryだけを信頼する。
(setopt trusted-content
	(list
		(abbreviate-file-name
			(file-name-as-directory my/dotfiles-repository))
		(abbreviate-file-name
			(file-name-as-directory my/dotfiles-workspace-root))))

(setopt
	package-install-upgrade-built-in t
	initial-scratch-message nil
	use-dialog-box nil
	ring-bell-function #'ignore
	read-process-output-max (* 1024 1024)
	completion-cycle-threshold 3
	tab-always-indent 'complete
	select-enable-clipboard t
	make-backup-files nil
	global-auto-revert-non-file-buffers t
	which-key-idle-delay 0.1
	text-mode-ispell-word-completion nil)

;; VCやdiffなど、Emacsの内部の処理はPOSIX shellの構文を前提とする。
(when-let* ((shell (or (executable-find "bash")
                      (executable-find "sh"))))
	(setq shell-file-name shell
      shell-command-switch "-c"))

(when-let* ((nu (executable-find "nu")))
	(setq explicit-shell-file-name nu))

(when (fboundp 'editorconfig-mode)
	(editorconfig-mode 1))
(setq reb-re-syntax 'string)

;; 履歴
(savehist-mode 1)
(recentf-mode 1)
(global-auto-revert-mode 1)
(electric-pair-mode 1)
(repeat-mode 1)

(require 'package)
(setq package-archives
   '(("gnu" . "https://elpa.gnu.org/packages/")
       ("nongnu" . "https://elpa.nongnu.org/nongnu/")
       ("melpa" . "https://melpa.org/packages/")))

;; Emacs 30に内蔵のCompatは`compat-call'を誤って展開することがあるので、
;; ほかのpackageより先にarchiveのCompatを読み込む。
(defun my/ensure-external-package (pkg)
	"PKGをpackage archiveから入れて、有効にする."
	(unless (assq pkg package-alist)
		(unless package-archive-contents
			(package-refresh-contents))
		(let ((package-install-upgrade-built-in t))
			(package-install pkg)))
	(package-activate pkg))

(my/ensure-external-package 'compat)
(require 'compat)

(unless (package-installed-p 'use-package)
	(package-refresh-contents)
	(package-install 'use-package))

(require 'use-package)
;; packageの版は固定しない。更新コストを受け入れられないため。
(setq use-package-always-ensure t)

(use-package
	exec-path-from-shell
	:config
	(when-let* ((nu (executable-find "nu")))
		(setq exec-path-from-shell-shell-name nu))
	(exec-path-from-shell-initialize))

(which-key-mode 1)

(setq
	scroll-margin 0
	scroll-conservatively 101
	scroll-up-aggressively nil
	scroll-down-aggressively nil
	scroll-preserve-screen-position t)

(setq clean-buffer-list-delay-general (/ 4.0 24.0)
	clean-buffer-list-delay-special (* 30 60)
	clean-buffer-list-kill-buffer-names '("*Help*"
														 "*Apropos*"
														 "*Buffer List*"
														 "*Compile-Log*"
														 "*info*"
														 "*vc*"
														 "*vc-diff*"
														 "*diff*"
														 "*Message*"))
(midnight-mode 1)
(run-with-timer (* 30 60) (* 30 60) #'clean-buffer-list)

;; emacsclient経由で開かれたbufferを別tabで表示する
(setq server-window #'switch-to-buffer-other-tab)

(provide 'init-core)

;;; init-core.el ends here
