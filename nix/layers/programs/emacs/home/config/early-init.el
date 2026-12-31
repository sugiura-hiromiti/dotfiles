;;; early-init.el --- frameを作る前に読む設定。小さく保つ -*- lexical-binding: t; -*-


;;; Commentary:
;;

;;; Code:

;; frameの大きさはOmniWMが決めるので、Emacsには変えさせない。
(setq frame-inhibit-implied-resize t
   frame-resize-pixelwise t)

(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)

(provide 'early-init)

;;; early-init.el ends here
