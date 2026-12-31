;;; init-ts.el --- tree-sitterの設定 -*- lexical-binding: t; -*-

;;; Commentary:
;;

(require 'treesit)

(setopt
	treesit-font-lock-level 4
	treesit-auto-install-grammar 'always
	treesit-enabled-modes
	'(rust-ts-mode
		 json-ts-mode
		 toml-ts-mode
		 lua-ts-mode
		 yaml-ts-mode))

(dolist (source
			'((nix "https://github.com/nix-community/tree-sitter-nix")
				 (nu "https://github.com/nushell/tree-sitter-nu")
				 (kdl "https://github.com/tree-sitter-grammars/tree-sitter-kdl")
				 (haskell "https://github.com/tree-sitter/tree-sitter-haskell")))
	(add-to-list 'treesit-language-source-alist source)
	(treesit-ensure-installed (car source)))

;;; Code:

(use-package md-ts-mode
	:config
	(md-ts-mode-enable-global))

(use-package nix-ts-mode)

(use-package kdl-ts-mode
	:vc (:url "https://github.com/dataphract/kdl-ts-mode"
			 :rev :newest)
	:config
	(setq kdl-ts-mode-indent-offset 3))

(use-package nu-ts-mode
	:mode "\\.nu\\'"
	:interpreter "nu")

(use-package haskell-ts-mode
	:mode "\\.hs\\'")

(use-package treesit-auto
	:demand t
	:custom
	(treesit-auto-install t)
	:config
	(treesit-auto-add-to-auto-mode-alist 'all)
	(global-treesit-auto-mode 1))

(provide 'init-ts)

;;; init-ts.el ends here
