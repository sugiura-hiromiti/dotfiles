;;; init-misc.el --- init-misc -*- lexical-binding: t; -*-

;;; Commentary:
;;

;;; Code:

(declare-function flymake-mode "flymake")
(declare-function eglot-managed-p "eglot")
(declare-function hl-todo-flymake "hl-todo")
(defvar flymake-diagnostic-functions)

(add-to-list
	'safe-local-variable-values
	'(package-lint--sane-prefixes . "^omi/"))

(defun my/hl-todo-flymake-setup ()
	"現在のbufferでhl-todoのFlymake diagnosticsを有効化する。."
	(add-hook 'flymake-diagnostic-functions #'hl-todo-flymake nil t)
	(flymake-mode 1))

(defun my/eglot-hl-todo-flymake-setup ()
	"Eglotがbackendを置き換えた後にhl-todoのdiagnosticsを戻す."
	(when (and (eglot-managed-p) (bound-and-true-p hl-todo-mode))
		(my/hl-todo-flymake-setup)))

(use-package ghostel
	:commands (ghostel
					 ghostel-compile
					 ghostel-project
					 ghostel-project-list-buffers
					 ghostel-list-buffers)
	:custom
	(ghostel-module-auto-install 'download)
	(ghostel-max-scrollback (* 10 1024 1024)))

(use-package ghostel-compile
	:ensure nil
	:hook (after-init . ghostel-compile-global-mode))

(use-package diff-hl
	:config
	(require 'my-diff-hl)
	(global-diff-hl-mode)
	(diff-hl-flydiff-mode 1))

(use-package majutsu
	:vc (:url "https://github.com/0WD0/majutsu"
			 :rev :newest))

(use-package envrc
	:hook (after-init . envrc-global-mode))

(use-package hl-todo
	:hook (prog-mode . hl-todo-mode)
	:init
	(add-hook 'prog-mode-hook #'my/hl-todo-flymake-setup 90)
	(add-hook 'eglot-managed-mode-hook #'my/eglot-hl-todo-flymake-setup))

(with-eval-after-load 'project
	(add-to-list 'project-vc-extra-root-markers
		".luarc.json"))

(use-package compile
	:ensure nil
	:custom
	(compilation-auto-jump-to-first-error nil)
	(compilation-always-kill t)
	(compile-command "nix flake check")
	:hook
	((compilation-filter . ansi-color-compilation-filter)
		(compilation-filter . ansi-osc-compilation-filter))
	:config
	(require 'ansi-color)
	(require 'ansi-osc)
	(setq ansi-color-for-compilation-mode t
		ansi-osc-for-compilation-buffer t))

(defun my/compilation-close-on-success (buffer status)
	"If STATUS is success, close BUFFER."
	(when (and (string-match-p "\\`finished'" status)
				(with-current-buffer buffer
					(zerop (+ compilation-num-errors-found
								 compilation-num-warnings-found))))
		(run-at-time
			1 nil
			(lambda (buf)
				(when (and (buffer-live-p buf)
							(not (eq buf (window-buffer (selected-window)))))
					(delete-windows-on buf)))
			buffer)))

(add-hook 'compilation-finish-functions
	#'my/compilation-close-on-success)

(provide 'init-misc)

;;; init-misc.el ends here
