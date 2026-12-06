;;; sm-util.lsp --- string, plist and numeric helpers. No VLA dependency.

(defun sm:trim (s / n)
  (if (null s) ""
    (progn
      (while (and (> (strlen s) 0) (= (ascii s) 32))
        (setq s (substr s 2)))
      (while (and (> (strlen s) 0) (= (ascii (substr s (strlen s))) 32))
        (setq s (substr s 1 (1- (strlen s)))))
      s)))

(defun sm:split (s delim / out i c start)
  (if (null s) (setq s ""))
  (setq out nil start 1 i 1)
  (while (<= i (strlen s))
    (setq c (substr s i 1))
    (if (= c delim)
      (progn
        (setq out (cons (sm:trim (substr s start (- i start))) out)
              start (1+ i))))
    (setq i (1+ i)))
  (reverse (cons (sm:trim (substr s start)) out)))

(defun sm:join (lst delim / out)
  (if (null lst) ""
    (progn
      (setq out (car lst))
      (foreach x (cdr lst) (setq out (strcat out delim x)))
      out)))

(defun sm:csv-line (line / out field i c inq n)
  (setq out nil field "" inq nil i 1 n (strlen line))
  (while (<= i n)
    (setq c (substr line i 1))
    (cond
      ((= c "\"")
       (if (and inq (< i n) (= (substr line (1+ i) 1) "\""))
         (progn (setq field (strcat field "\"")) (setq i (1+ i)))
         (setq inq (not inq))))
      ((and (= c ",") (not inq))
       (setq out (cons (sm:trim field) out) field ""))
      (t (setq field (strcat field c))))
    (setq i (1+ i)))
  (reverse (cons (sm:trim field) out)))

(defun sm:strip-bom (s)
  (if (and (>= (strlen s) 3)
           (= (ascii (substr s 1 1)) 239)
           (= (ascii (substr s 2 1)) 187)
           (= (ascii (substr s 3 1)) 191))
    (substr s 4)
    s))

;; Property lists: (:key1 value1 :key2 value2 ...)
(defun sm:get (rec key / found hit)
  (setq found nil hit nil)
  (while (and rec (not hit))
    (if (= (car rec) key)
      (progn (setq found (cadr rec) hit T))
      (setq rec (cddr rec))))
  found)

(defun sm:put (rec key val / out done)
  (setq out nil done nil)
  (while rec
    (if (= (car rec) key)
      (progn
        (setq out (cons val (cons key out)) done T)
        (setq rec (cddr rec)))
      (progn
        (setq out (cons (cadr rec) (cons (car rec) out)))
        (setq rec (cddr rec)))))
  (setq out (reverse out))
  (if done out (append out (list key val))))

(defun sm:num (s / v)
  (cond ((numberp s) s)
        ((null s) 0.0)
        (T (progn (setq v (distof s 2)) (if v v 0.0)))))
