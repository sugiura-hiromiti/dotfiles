;;; early-init.el --- frameを作る前に読む設定。小さく保つ -*- lexical-binding: t; -*-


;;; Commentary:
;;

;;; Code:

;; 内蔵の`treesit'は組み込みpackageの一覧にないので、依存に挙げたpackageを有効にすると
;; "Required package `treesit-0' is unavailable"と出る。
;; (with-eval-after-load 'package
;; 	(require 'finder-inf nil t)
;; 	(unless (assq 'treesit package--builtins)
;; 		(push `(treesit . ,(package-make-builtin nil "Tree-sitter support"))
;; 			package--builtins)))

;; frameの大きさはOmniWMが決めるので、Emacsには変えさせない。
(setq frame-inhibit-implied-resize t
   frame-resize-pixelwise t)

(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)

(provide 'early-init)

;;; early-init.el ends here
