;;; my-project-frame.el --- projectごとにframeを分ける -*- lexical-binding: t; -*-

;;; Commentary:
;;

;;;

;;; Code:

(require 'project)
(require 'seq)

(defun project-frame-directory-scope (directory)
	"DIRECTORYに対するプロジェクトスコープを判定して返す."
	(let ((default-directory directory))
		(if-let* ((project (project-current nil)))
			(project-frame-normalize-project-root (project-root project))
			'projectless)))







(defvar project-frame--display-log nil)

(defun project-frame--probe-display (buffer &rest _action)
	"BUFFERの属性を記録する."
	(when-let* ((buffer (get-buffer buffer))
					  (frame (selected-frame)))
		(push
			(list
				:buffer (buffer-name buffer)
				:buffer-scope (project-frame-buffer-scope buffer)
				:frame-scope (project-frame-frame-scope frame))
			project-frame--display-log))
	nil)

(defvar project-frame--mismatches nil)

(defun project-frame--audit ()
	"Frameとscopeが合致しないbufferを記録する."
	(dolist (frame (project-frame-managed-frames))
		(dolist (window (window-list frame 'nomini))
			(let ((buffer (window-buffer window)))
				(unless (project-frame-compatible-p frame buffer)
					(push
						(list
							:buffer (buffer-name buffer)
							:buffer-scope (project-frame-buffer-scope buffer)
							:frame-scope (project-frame-frame-scope frame))
						project-frame--mismatches))))))

(add-hook 'window-state-change-hook
	#'project-frame--audit)

(defun project-frame-invalid-windows ()
	"スコープ違反している(FRAME . WINDOW)の組を返す."
	(let (invalid)
		(dolist (frame (project-frame-managed-frames))
			(dolist (window (window-list frame 'nomini))
				(unless (project-frame-compatible-p
							  frame (window-buffer window))
					(push (cons frame window) invalid))))
		(nreverse invalid)))



(defun project-frame-reconcile-window (&optional window)
	"WINDOWのバッファが現在のframeに合わない場合は別フレームに移動し元のwindowは削除する."
	(interactive)
	(let* ((window (or window (selected-window)))
				(frame (window-frame window))
				(buffer (window-buffer window)))
		(cond
			((not (project-frame-managed-frame-p frame))
				nil)
			((project-frame-compatible-p frame buffer)
				t)
			(t
				(project-frame-display-buffer buffer nil)
				(project-frame-close-window window)))))

(defvar project-frame--reconciling nil)

(defun project-frame-reconcile ()
	"Scopeの一致しない全てのwindowを適切なframeに移動する."
	(interactive)
	(unless project-frame--reconciling
		(let ((project-frame-reconciling t))
			(dolist (entry (project-frame-invalid-windows))
				(let ((window (cdr entry)))
					(when (window-live-p window)
						(project-frame-reconcile-window window))))))
	(project-frame-valid-state-p))

(provide 'my-project-frame)

;;; my-project-frame.el ends here
