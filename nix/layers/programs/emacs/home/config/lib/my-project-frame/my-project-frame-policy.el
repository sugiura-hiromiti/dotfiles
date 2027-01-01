;;; my-project-frame-policy.el --- policyを管理する入口 -*- lexical-binding: t; -*-

;;; Commentary:
;;

;;; Code:

(require 'my-project-frame-data)
(require 'project)

;; TODO: project.elのproject判定とmy-project-frameのscope判定を同期させるべきか判断する
;; 同期させない場合：実装がより楽
;; 同期させる場合：project.elを利用する他のpackageとも歩調があう

(defcustom my-project-frame-policies '(my-project-frame-policy-project-el)
	"Policy関数のhook.各関数はBUFFERを受け取りscopeを返す."
	:type 'hook
	:group 'my-project-frame)

(defcustom my-project-frame-policies-temporal-p '()
	"PersonalChoreかどうかを判定する関数群."
	:type 'hook
	:group 'my-project-frame)

(defun my-project-frame-policy-temporal (buffer)
	"BUFFERが一次的な作業領域であれば'my-project-frame-temporal'、そうでなければnil."
	(let ((buffer (get-buffer buffer)))
		(when (buffer-live-p buffer)
			(with-current-buffer buffer
				(or (run-hook-with-args-until-success
						 'my-project-frame-policies-temporal-p buffer)
					nil)))))

(defun my-project-frame-policy-project-el (buffer)
	"Project.elの判定をそのまま使うpolicy.  BUFFERのscopeを返す."
	(with-current-buffer buffer
		(if-let* ((root (project-current nil)))
			(my-project-frame-normalize-project-root root)
			'projectless)))

(defun my-project-frame-normalize-project-root (root)
	"ROOTをproject-frameの統一表現にnormalizeする.
契約は以下.
1. absolute.
2. symlink解決済み.
3. 必ず末尾/."
	(when (file-remote-p root)
		(error "Remoteのproject rootには、まだ対応していない: %s" root))
	(file-name-as-directory
		(file-truename
			(expand-file-name root))))

;; TODO: project判定以外にも,emacsでよくある
;; "せっかく綺麗に揃えたwindow layoutがhelpやcompileで破壊される"
;; に対する回答としてmy-project-frameは使えるかもしれない。
;; その場合、child frameも生成対象として選べるようにすると活用の幅が広がる

(provide 'my-project-frame-policy)

;;; my-project-frame-policy.el ends here
