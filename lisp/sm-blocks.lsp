;;; sm-blocks.lsp --- generic CAD block operations. No business knowledge.
;;; The business layer passes block name, layer, position and attribute values;
;;; this layer never interprets what a point or a project means.

(defun sm:acad-doc ()
  (vla-get-ActiveDocument (vlax-get-acad-object)))

(defun sm:ensure-layer (doc layer / layers obj)
  (setq layers (vla-get-Layers doc))
  (setq obj (vl-catch-all-apply 'vla-item (list layers layer)))
  (if (vl-catch-all-error-p obj)
    (vla-Add layers layer)
    obj))

(defun sm:block-path (blockname)
  (strcat *sm:block-dir* "/" blockname ".dwg"))

(defun sm:block-attrs (obj / out)
  (setq out nil)
  (foreach a (vlax-invoke obj 'GetAttributes)
    (setq out (cons (cons (strcase (vla-get-TagString a))
                          (vla-get-TextString a)) out)))
  (reverse out))

(defun sm:block-set-attrs (obj attrs / tag val)
  (foreach a (vlax-invoke obj 'GetAttributes)
    (setq tag (strcase (vla-get-TagString a))
          val (cdr (assoc tag attrs)))
    (if val (vla-put-TextString a val)))
  T)

(defun sm:block-insert (doc blockname layer pt attrs / ms obj result)
  (setq ms (vla-get-ModelSpace doc))
  (setq result
    (vl-catch-all-apply
      '(lambda ()
         (sm:ensure-layer doc layer)
         (setq obj (vla-InsertBlock ms (vlax-3d-point pt)
                     (sm:block-path blockname) 1.0 1.0 1.0 0.0))
         (vla-put-Layer obj layer)
         (sm:block-set-attrs obj attrs)
         obj)))
  (if (vl-catch-all-error-p result) nil result))

(defun sm:block-position (obj)
  (cdr (assoc 10 (entget (vlax-vla-object->ename obj)))))

(defun sm:block-move (obj pt / base)
  (setq base (sm:block-position obj))
  (vla-Move obj (vlax-3d-point base) (vlax-3d-point pt))
  T)

(defun sm:block-delete (obj)
  (vla-Delete obj)
  T)

(defun sm:block-references (doc / out)
  (setq out nil)
  (vlax-for o (vla-get-ModelSpace doc)
    (if (= (vla-get-ObjectName o) "AcDbBlockReference")
      (setq out (cons o out))))
  (reverse out))

(defun sm:block-name (obj / n)
  (setq n (vl-catch-all-apply 'vla-get-EffectiveName (list obj)))
  (if (vl-catch-all-error-p n) (vla-get-Name obj) n))

(defun sm:select-block (/ e)
  (setq e (car (entsel "\nSelect a monitoring point block: ")))
  (if e (vlax-ename->vla-object e) nil))

(defun sm:count-inc (counts key / out found e)
  (setq out nil found nil)
  (foreach e counts
    (if (= (car e) key)
      (progn
        (setq out (cons (cons key (1+ (cdr e))) out) found T))
      (setq out (cons e out))))
  (if found (reverse out) (reverse (cons (cons key 1) out))))

(defun sm:count-by-project (doc / counts obj atts projects)
  (setq counts nil)
  (foreach obj (sm:block-references doc)
    (setq atts (sm:block-attrs obj)
          projects (sm:split (or (cdr (assoc *sm:attr-projects* atts)) "") *sm:sep*))
    (foreach p projects (setq counts (sm:count-inc counts p))))
  counts)
