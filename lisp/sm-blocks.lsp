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

;; Lee-Mac style: open the source drawing with ObjectDBX and copy the NAMED
;; block definition into the current drawing once, then insert by name.
(defun sm:dbx-open (dwg / dbx ver r)
  (setq ver (atoi (getvar "ACADVER")))
  (setq dbx
    (vlax-create-object
      (if (< ver 16) "ObjectDBX.AxDbDocument"
        (strcat "ObjectDBX.AxDbDocument." (itoa ver)))))
  (setq r (vl-catch-all-apply 'vla-open (list dbx dwg)))
  (if (vl-catch-all-error-p r)
    (progn (vlax-release-object dbx) nil)
    dbx))

(defun sm:import-block (doc name / dbx src dest r)
  (if (not (tblsearch "BLOCK" name))
    (progn
      (setq dbx (sm:dbx-open (sm:block-path name)))
      (if dbx
        (progn
          (setq src (vl-catch-all-apply 'vla-item
                      (list (vla-get-Blocks dbx) name)))
          (if (not (vl-catch-all-error-p src))
            (progn
              (setq dest (vla-get-Blocks doc))
              (setq r (vl-catch-all-apply 'vlax-invoke
                        (list dbx 'CopyObjects (list src) dest)))))
          (vlax-release-object dbx)))))
  (tblsearch "BLOCK" name))

;; XData is the reliable fallback when a block definition carries no live
;; attributes (common with DWG-imported definitions in Civil 3D).
(defun sm:as-string (v)
  (if (= (type v) 'STR) v ""))

(defun sm:xdata-set (obj key val / en ed)
  (setq en (vlax-vla-object->ename obj))
  (regapp key)
  (setq ed (entget en))
  (entmod
    (append ed
      (list (list -3 (list key (cons 1000 (sm:as-string val)))))))
  T)

(defun sm:xdata-get (obj key / xd)
  (setq xd (assoc -3 (entget (vlax-vla-object->ename obj) (list key))))
  (sm:as-string (cdr (assoc 1000 (cdr (assoc key (cdr xd)))))))

(defun sm:block-attrs (obj / out atts)
  (setq out nil)
  (setq atts (vlax-invoke obj 'GetAttributes))
  (if atts
    (foreach a atts
      (setq out (cons (cons (strcase (vla-get-TagString a))
                            (sm:as-string (vla-get-TextString a))) out))))
  (if (= (length out) 0)
    (setq out
      (list (cons "ID" (sm:xdata-get obj "SM_ID"))
            (cons "PROJECTS" (sm:xdata-get obj "SM_PROJECTS")))))
  (reverse out))

(defun sm:block-set-attrs (obj attrs / tag val atts)
  (setq atts (vlax-invoke obj 'GetAttributes))
  (if atts
    (foreach a atts
      (setq tag (strcase (vla-get-TagString a))
            val (cdr (assoc tag attrs)))
      (if val (vla-put-TextString a val))))
  (sm:xdata-set obj "SM_ID" (cdr (assoc "ID" attrs)))
  (sm:xdata-set obj "SM_PROJECTS" (cdr (assoc "PROJECTS" attrs)))
  T)

(defun sm:block-insert (doc blockname layer pt attrs / ms obj result)
  (setq result
    (vl-catch-all-apply
      '(lambda ()
         (sm:ensure-layer doc layer)
         (sm:import-block doc blockname)
         (setq ms (vla-get-ModelSpace doc))
         (setq obj (vla-InsertBlock ms (vlax-3d-point pt)
                     blockname 1.0 1.0 1.0 0.0))
         (vl-catch-all-apply 'vla-put-Layer (list obj layer))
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
    (if (wcmatch (sm:block-name obj) "SM-*")
      (progn
        (setq atts (sm:block-attrs obj)
              projects (sm:split (sm:as-string (cdr (assoc *sm:attr-projects* atts))) *sm:sep*))
        (foreach p projects
          (if (/= p "") (setq counts (sm:count-inc counts p)))))))
  counts)
