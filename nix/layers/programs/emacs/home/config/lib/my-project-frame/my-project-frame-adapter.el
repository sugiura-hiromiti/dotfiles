;;; my-project-frame-adapter.el --- 具体的なemacs操作をする関数を提供する -*- lexical-binding: t; -*-

;;; Commentary:
;;

;;; Code:

(defun project-frame-create-frame (buffer)
	"BUFFERのスコープに対応するフレームが存在しない場合新たにframeを作成する."
	(let* ((buffer (get-buffer buffer))
				(scope (project-frame-buffer-scope buffer)))
		(when (project-frame-for-scope scope)
			(error "Scope %Sのframeは、すでにある" scope))
		(with-current-buffer buffer
			(make-frame
				`((project-frame-scope
					  . ,(unless (eq scope 'projectless)
							  scope)))))))

(defun project-frame-for-buffer (buffer)
	"BUFFERの所属するべきフレームを返す.必要に応じて作成までする."
	(let* ((buffer (get-buffer buffer))
				(scope (project-frame-buffer-scope buffer)))
		(or (project-frame-for-scope scope)
			(project-frame-create-frame buffer))))

(defun project-frame-display-buffer (buffer _alist)
	"BUFFERを対応するframeで表示する."
	(let* ((buffer (get-buffer buffer))
				(frame (project-frame-for-buffer buffer))
				(window (or (get-buffer-window buffer frame)
							  (let ((selected (frame-selected-window frame)))
								  (if (window-minibuffer-p selected)
									  (car (window-list frame 'nomini))
									  selected)))))
		(set-window-buffer window buffer)
		window))

(defun project-frame-close-window (window)
	"WINDOW, tab, frameを閉じる."
	(pcase (window-deletable-p window)
		('t
			(delete-window window)
			t)
		('tab
			(with-selected-frame (window-frame window)
				(tab-bar-close-tab))
			(not (window-live-p window)))
		('frame
			(delete-frame (window-frame window))
			t)
		(_ nil)))

(provide 'my-project-frame-adapter)

;;; my-project-frame-adapter.el ends here
