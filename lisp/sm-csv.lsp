;;; sm-csv.lsp --- CSV reading into plain Lisp lists. No VLA dependency.

(defun sm:csv-read (path / f line rows first)
  (setq rows nil)
  (if (setq f (open path "r"))
    (progn
      (while (setq line (read-line f))
        (if (> (strlen line) 0)
          (setq rows (cons (sm:csv-line line) rows))))
      (close f)
      (setq rows (reverse rows))
      (if (and rows (car rows))
        (progn
          (setq first (car rows))
          (setq first (cons (sm:strip-bom (car first)) (cdr first)))
          (setq rows (cons first (cdr rows)))))
      rows)
    nil))
