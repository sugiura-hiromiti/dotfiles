;;; my-diff-hl.el --- diff-hlをJJに対応させる -*- lexical-binding: t; -*-

(require 'diff-hl)

(defvar vc-jj-program)

(defun my/diff-hl-resolved-revision (original backend revision)
  "Vc-jjの内部に頼らずに、JJのREVISIONのcommit IDを返す.
BACKENDがJJでなければ、ORIGINALに任せる."
  (if (not (eq backend 'JJ))
      (funcall original backend revision)
    (require 'vc-jj)
    (with-temp-buffer
      (let ((status (process-file vc-jj-program nil (list (current-buffer) nil)
                                  nil "log" "--no-graph" "-r" revision
                                  "-T" "commit_id" "-n" "1")))
        (unless (eq status 0)
          (error "JJのrevisionを引けない (status %s)" status)))
      (goto-char (point-max))
      (unless (bobp)
        (when (bolp) (forward-char -1))
        (buffer-substring-no-properties (line-beginning-position)
                                        (line-end-position))))))

;; diff-hlはvc-jj--process-linesに、vc-jj 0.5でなくなった引数infileを渡す。
;; https://github.com/dgutov/diff-hl/blob/master/diff-hl.el
(advice-add 'diff-hl-resolved-revision :around #'my/diff-hl-resolved-revision)

(provide 'my-diff-hl)
;;; my-diff-hl.el ends here
