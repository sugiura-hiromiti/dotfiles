;;; my-project-frame-domain.el --- define domain rule of my-project-frame -*- lexical-binding: t; -*-

;;; Commentary:
;;

;;; Code:

(defun project-frame-frame-scope (&optional frame)
	"FRAMEがどのプロジェクトに属するかを判定する."
	(or (frame-parameter (or frame (selected-frame))
			 'project-frame-scope)
		'projectless))

(defun project-frame-compatible-p (frame buffer)
	"FRAMEとBUFFERが同じprojectに属するかを判定する."
	(equal (project-frame-buffer-scope buffer) (project-frame-frame-scope frame)))

(defun project-frame-valid-p (&optional frame)
	"FRAME内の全てのwindowに対してframeのprojectとwindowが表示するbufferのprojectが一致する事を検証する."
	(let* ((frame (or frame (selected-frame)))
				(scope (project-frame-frame-scope frame)))
		(seq-every-p
			(lambda (window)
				(equal scope
					(project-frame-buffer-scope (window-buffer window))))
			(window-list frame 'nomini))))

(defun project-frame-valid-state-p ()
	"1. 全frameがproject-frame-valid-p.
2. 同じprojectのframeが2つ以上存在しない."
	(let ((frames (project-frame-managed-frames))
			  (seen-scopes nil))
		(and ;; 全てのフレームはframeのscope内のバッファのみを持つ
			(seq-every-p #'project-frame-valid-p frames)
			;; 全てのスコープは1つのフレームに属する
			(seq-every-p
				(lambda (frame)
					(let ((scope (project-frame-frame-scope frame)))
						(if (member scope seen-scopes)
							nil
							(push scope seen-scopes)
							t)))
				frames))))

(defun project-frame-for-scope (scope)
	"Return the unique frame asigned to SCOPE."
	(let ((frames
				(seq-filter
					(lambda (frame)
						(equal (project-frame-frame-scope frame)
							scope))
					(project-frame-managed-frames))))
		(pcase frames
			('() nil)
			(`(,frame) frame)
			(_
				(error "Multiple frames have project scope %S" scope)))))

(defun project-frame-set-frame-scope (frame scope)
	"FRAMEにSCOPEを設定する."
	(let* ((scope
				 (if (eq scope 'projectless)
					 'projectless
					 (project-frame-normalize-project-root scope)))
				(existing (project-frame-for-scope scope)))
		;; 1 project = 1 frame
		(when (and existing
					(not (eq existing frame)))
			(error "Scope %S already belongs to another frame" scope))
		;; frame内で現在表示中のbufferが全てscopeでなければscopeを変更した瞬間にinvariant違反となる
		(unless
			(seq-every-p
				(lambda (window)
					(equal scope
						(project-frame-buffer-scope (window-buffer window))))
				(window-list frame 'nomini))
			(error "Frame contains buffers incompatible with scope %S" scope))
		(set-frame-parameter
			frame
			'project-frame-scope
			(unless (eq  scope 'projectless)
				scope))
		frame))

(defun project-frame-display-buffer-condition (buffer _action)
	"BUFFERが別のframeのスコープに属する場合non  nilを返す."
	(let ((buffer (get-buffer buffer))
			  (frame (selected-frame)))
		(and buffer
			(project-frame-managed-frame-p frame)
			(not (project-frame-compatible-p frame buffer)))))








(provide 'my-project-frame-domain)

;;; my-project-frame-domain.el ends here
