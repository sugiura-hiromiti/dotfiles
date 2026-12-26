;;; init.el --- entry point of my emacs config -*- lexical-binding: t; -*-

;;; Code:

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))
(add-to-list 'load-path (expand-file-name "lib" user-emacs-directory))
(require 'xdg)
(let ((custom-dir (expand-file-name "emacs" (xdg-state-home))))
	(make-directory custom-dir t)
	(setq custom-file (expand-file-name "custom.el" custom-dir)))
(when (file-exists-p custom-file)
	(load custom-file nil 'nomessage))

;;; Commentary:
;;

(require 'treesit)

(require 'init-paths)
(require 'init-core)
(require 'init-ui)
(require 'init-search)
(require 'init-edit)
(require 'init-lsp)
(require 'init-navi)
(require 'init-misc)
(require 'init-ts)
(require 'init-org)

(provide 'init)

;;; init.el ends here
