;;; my-project-frame.el --- project-frame.el -*- lexical-binding: t; -*-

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

(defun project-frame-managed-frame-p (frame)
	"FRAMEが通常のgraphical frameの場合はnon-nilを返す."
	(and (display-graphic-p frame)
		(null (frame-parameter frame 'parent-frame))
		(not (frame-parameter frame 'tooltip))))

(defun project-frame-managed-frames ()
	"My-project-frameの管理対象である可視フレームの全リストを返す."
	(seq-filter #'project-frame-managed-frame-p (frame-list)))

(defun project-frame-create-frame (buffer)
	"BUFFERのスコープに対応するフレームが存在しない場合新たにframeを作成する."
	(let* ((buffer (get-buffer buffer))
				(scope (project-frame-buffer-scope buffer)))
		(when (project-frame-for-scope scope)
			(error "Frame for scope %S already exists" scope))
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
