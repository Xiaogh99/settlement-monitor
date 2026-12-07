# Does Lee Mac use `vla-AddAttribute`?

## Direct answer

**No.** Lee Mac's published AutoLISP code (first-party repo `C:\Users\xiao\projects\lee-mac-website`) contains **zero** occurrences of `AddAttribute` / `vla-AddAttribute` in any of its 424 HTML pages, 169 `.lsp` files, or docs. He does not use `vla-AddAttribute` to create attribute definitions.

What he does instead:

- **Read/write attribute values** on existing block references, using either Visual LISP (`vla-get-tagstring` / `vla-get-textstring` / `vla-put-textstring` via `vlax-invoke blk 'getattributes`) or vanilla LISP (`entnext` + `entget`, checking for `"ATTRIB"`).
- He never needs to create an `ATTDEF` entity in his published libraries; his code only *inspects* `ATTDEF` entities (3 occurrences, all comparisons).

The correct way to call `vla-AddAttribute` (if you choose to use it) comes from Autodesk, and the argument order in our failing call is **wrong** — see [Application to our error](#application-to-our-error).

---

## Evidence from Lee Mac's own code

### 1. No `AddAttribute` anywhere

Method: case-insensitive recursive search for `addattribute` across all files in the repo returned no files; a search for `vla-Add*` calls found only `vla-addmtext`, `vla-addtext`, `vla-addtable`, `vla-addcustominfo`, `vla-addxrecord`, `vla-addobject`, `vla-addline`, `vla-addpoint`, `vla-addlightweightpolyline` — **no** `vla-addattribute`.

Citation: `C:\Users\xiao\projects\lee-mac-website` (whole-repo grep, `--include="*.lsp" --include="*.html"`).

### 2. Actual call pattern: Visual LISP attribute access

`C:\Users\xiao\projects\lee-mac-website\lisp\AttributeFunctions.lsp:7-9`:

```lisp
(defun LM:vl-getattributevalue ( blk tag )
    (setq tag (strcase tag))
    (vl-some '(lambda ( att ) (if (= tag (strcase (vla-get-tagstring att))) (vla-get-textstring att))) (vlax-invoke blk 'getattributes))
)
```

`C:\Users\xiao\projects\lee-mac-website\lisp\AttributeFunctions.lsp:19-28`:

```lisp
(defun LM:vl-setattributevalue ( blk tag val )
    (setq tag (strcase tag))
    (vl-some
       '(lambda ( att )
            (if (= tag (strcase (vla-get-tagstring att)))
                (progn (vla-put-textstring att val) val)
            )
        )
        (vlax-invoke blk 'getattributes)
    )
)
```

Both operate on an existing block reference's attribute **references**; neither creates an attribute definition.

### 3. Actual call pattern: vanilla LISP attribute access

`C:\Users\xiao\projects\lee-mac-website\lisp\AttributeFunctions.lsp:60-61`:

```lisp
(defun LM:getattributevalue ( blk tag / enx )
    (if (and (setq blk (entnext blk)) (= "ATTRIB" (cdr (assoc 0 (setq enx (entget blk))))))
```

This walks subentities with `entnext` and matches DXF group 0 = `"ATTRIB"`. Again, read-only.

### 4. `ATTDEF` appears only as a check, never as a creation

The only `"ATTDEF"` strings in the `.lsp` corpus are equality checks:

- `lisp\BurstUpgradedV1-7.lsp:235` — `(if (= "ATTDEF" (cdr (assoc 0 enx)))`
- `lisp\DynAttWidthV1-2.lsp:184` — `(= "ATTDEF" (cdr (assoc 0 (setq tmx (entget tmp)))))`
- `lisp\NumIncV4-2.lsp:3593` — `(if (= "ATTDEF" (cdr (assoc 0 (setq d (entget c)))))`

There is no `(entmake '((0 . "ATTDEF") ...))` anywhere in the repo.

---

## Official Autodesk documentation (authoritative signature)

Source: "AddAttribute Method (ActiveX)", Autodesk help —
https://help.autodesk.com/view/ACDLT/2025/DEU?guid=GUID-53417B1F-C6F1-4818-AD43-8C5F81E36BCA

Verbatim VBA signature:

```vb
RetVal = object.AddAttribute(Height, Mode, Prompt, InsertionPoint, Tag, Value)
```

Argument order (all input-only):

| # | Argument | Type |
|---|----------|------|
| 1 | `object` | `Block`, `ModelSpace`, or `PaperSpace` |
| 2 | `Height` | `Double` |
| 3 | `Mode` | `AcAttributeMode` enum |
| 4 | `InsertionPoint` | **Variant (three-element array of doubles)** — 3D WCS coordinates |
| 5 | `Tag` | `String` (non-null; no spaces or `!`) |
| 6 | `Value` | `String` (non-null default value) |

The Visual LISP example on the same page is:

```lisp
(vl-load-com)
(defun c:Example_AddAttribute()
  (setq acadObj (vlax-get-acad-object))
  (setq doc (vla-get-ActiveDocument acadObj))
  (setq insertionPoint (vlax-3d-point 5 5 0)
        attHeight 1
        attMode acAttributeModeVerify
        attPrompt "New Prompt"
        attTag "NEW_TAG"
        attValue "New Value")
  (setq modelSpace (vla-get-ModelSpace doc))
  (setq attributeObj (vla-AddAttribute modelSpace attHeight attMode attPrompt insertionPoint attTag attValue))
  (vla-ZoomAll acadObj)
)
```

Note: **`InsertionPoint` is the 4th argument, immediately after `Prompt`**, not the last argument. Also, `Tag` and `Value` are strings — the point must not be in their slot.

A second Autodesk page ("About Creating Attribute Definitions and Attribute References (VBA/ActiveX)") uses the same order:
https://help.autodesk.com/view/ACD/2026/ENU/?guid=GUID-906149DF-53E2-49F3-AC61-A79721C2C76E

---

## Working alternative for creating attribute definitions in a blank drawing

### Option A — ActiveX, with the correct argument order (recommended)

```lisp
(vl-load-com)
(defun _add-attdef (ms pt / )
  ;; ms  : VLA ModelSpace (or a Block object)
  ;; pt  : point list (x y z)
  (vla-AddAttribute
    ms
    1.0                 ; Height
    0                   ; Mode (0 = acAttributeModeNormal)
    "Point ID"          ; Prompt
    (vlax-3d-point pt)  ; InsertionPoint  <-- 4th, as VARIANT (3 doubles)
    "ID"                ; Tag
    ""                  ; Value
  )
)
```

`InsertionPoint` must be a variant holding a three-element double array; `vlax-3d-point` produces exactly that. If `pt` is a list `(x y z)`, pass it as `(vlax-3d-point pt)` (or `(vlax-3d-point x y z)`).

If the attribute must belong to a **block definition**, add it to a Block object (e.g. the object returned by `vla-Add` on the Blocks collection) rather than ModelSpace. Per the docs, attribute definitions created in model/paper space are not attached to any block: "An attribute definition is associated to the block for which it is created."

### Option B — vanilla `entmake` (no ActiveX / no variant coercion)

This is the standard DXF-entity technique; it is **not** taken from Lee Mac's repo (his published code contains no `ATTDEF` creation). It avoids variants entirely:

```lisp
(defun _entmake-attdef (pt / )
  (entmake
    (list
      '(0 . "ATTDEF")
      '(100 . "AcDbEntity")
      '(100 . "AcDbText")
      (cons 10 pt)      ; insertion point
      '(40 . 1.0)       ; text height
      '(1 . "")         ; default value
      '(100 . "AcDbAttributeDefinition")
      '(3 . "Point ID") ; prompt
      '(2 . "ID")       ; tag
      '(70 . 0)         ; attribute flags
    )
  )
)
```

---

## Application to our error

**Our failing call:**

```lisp
(vla-AddAttribute ms 1.0 0 "Point ID" "ID" "" pt)
```

**Root cause: argument order is wrong.** We placed the point `pt` **last**, but the official signature puts `InsertionPoint` **4th** (after `Prompt`, before `Tag`). Our call therefore maps as:

| Position | We passed | Expected | Result |
|----------|-----------|----------|--------|
| 4 | `"ID"` | InsertionPoint (Variant, 3 doubles) | string cannot coerce → **"lisp value has no coercion to VARIANT with this type"** |
| 5 | `""` | Tag (String) | wrong slot |
| 6 | `pt` | Value (String) | a point variant cannot coerce to a String |

This explains why swapping `pt` between `(vlax-3d-point ...)` and a plain list did **not** help: the point was never being passed to the `InsertionPoint` parameter at all — the coercion error came from the string `"ID"` sitting in the point slot (and, once that is fixed, from the point sitting in the string `Value` slot).

**Concrete fix — reorder to Height, Mode, Prompt, InsertionPoint, Tag, Value:**

```lisp
(vla-AddAttribute ms 1.0 0 "Point ID" (vlax-3d-point pt) "ID" "")
```

Checklist:

1. Put the point **4th**, wrapped in `(vlax-3d-point pt)` — do not pass a raw list for this parameter.
2. Put `Tag` (`"ID"`) 5th and `Value` (`""`, or a real default string) 6th.
3. Confirm `ms` is a VLA object (`vla-get-ModelSpace` or a Block object), and that `(vl-load-com)` has been called.
4. If the Attributes must be part of a block, call `vla-AddAttribute` on the block definition object, not on ModelSpace; then insert the block with `vla-InsertBlock`.
5. Alternative: use the `entmake` Option B above to bypass VARIANT coercion entirely.
