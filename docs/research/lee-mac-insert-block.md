# Lee Mac 是如何插入块的（First-party 源码调研）

调研日期：2026-12-07
一手资料：`C:\Users\xiao\projects\lee-mac-website\`（Lee Mac 官网镜像）中所有 `.lsp` 文件；官方资料：Autodesk Help。

## 直接结论

1. **Lee Mac 发布的 AutoLISP 代码中，创建块参照几乎只用 Visual LISP 的 `vla-insertblock`（ActiveX `InsertBlock` 方法）。** 对 `lisp/` 目录全量搜索未发现任何 `(command "_.INSERT" ...)` 或 `(command "INSERT" ...)` 调用；所有 `"INSERT"` 字符串命中都是 `ssget` / `entget` 中的**实体类型过滤**（`(0 . "INSERT")`），不是插入动作。也未发现用 `entmake` 创建 `INSERT` 块参照的代码。
2. **他绝大多数时候传入的是「块名」（当前图形块表中已存在的块定义名），而不是 DWG 路径。** 全部 5 处 `vla-insertblock` 调用中，4 处传块名，只有 1 处传外部 `.dwg` 文件路径（AutoBlockBreak）。
3. **他从另一个图形导入块的标准做法是「两步法」：ObjectDBX 打开源 DWG → `copyobjects` 把块**定义**复制进当前图形的块表 → 再按块名 `vla-insertblock`。** 这是 `ImportBlockV1-2.lsp` 的完整流程，也是回答"如何从别的图形导入块"的权威范例。

## 证据与代码

### 模式 A：按块名插入（主导模式）

`ImportBlockV1-2.lsp:109-116`（导入定义后按名字插入）：

```lisp
(if (setq ins (getpoint "\nSpecify point for block: "))
    (vla-insertblock
        (vlax-get-property doc (if (= 1 (getvar 'cvport)) 'paperspace 'modelspace))
        (vlax-3D-point (trans ins 1 0))
         blk                                   ; <- blk 是块名字符串，不是文件路径
         1.0 1.0 1.0
        (angle '(0.0 0.0) (trans (getvar 'ucsxdir) 0 (trans '(0.0 0.0 1.0) 1 0 t) t))
    )
    ...
)
```

`ObjectAlignV1-7.lsp:228-246`：先用 `vla-add` 在块表中新建临时定义 `bnm`，再把对象 `vla-copyobjects` 进去，最后 `(vla-insertblock ... bnm 1.0 1.0 1.0 0.0)`（第 242-246 行）。

`NumIncV4-2.lsp:2158`：`blk-nme` 来自界面块列表（`NumIncV4-2.lsp:1592`、`:1627`、`:1907`），是块名：

```lisp
obj (vla-insertblock acspc point blk-nme blk-scl# blk-scl# blk-scl# (+ xa txt-rot))
```

`PtManagerV2-4.lsp:1340-1347`：按块名插入，并**用 `vl-catch-all-apply` 包裹以捕获异常**，不让它冒泡崩溃：

```lisp
(if (vl-catch-all-error-p
      (setq iBlk
        (vl-catch-all-apply (function vla-InsertBlock)
          (list spc (vlax-3D-point pt) blk blkscl blkscl blkscl blkrot))))
  (progn
    (princ (strcat "\n** Error: " (vl-catch-all-error-message iBlk) " **"))
    ...
```

### 模式 B：直接把外部 DWG 路径传给 `vla-insertblock`（仅一例）

`AutoBlockBreakV1-9.lsp:162-164` 让用户浏览选择 `.dwg`：

```lisp
(= "Browse" sel)
(setq blk (getfiled "Select Block" "" "dwg" 16))
```

随后 `AutoBlockBreakV1-9.lsp:180-192` 把该路径原样作为 `Name` 参数传入：

```lisp
(setq obj
    (vla-insertblock
        (vlax-get-property (LM:acdoc) (if (= 1 (getvar 'cvport)) 'paperspace 'modelspace))
        (vlax-3D-point (trans ins 1 0))
        blk                                   ; <- 此处 blk 是 .dwg 文件路径
        1.0 1.0 1.0
        (angle '(0.0 0.0 0.0) (trans (getvar 'ucsxdir) 0 (trans '(0.0 0.0 1.0) 1 0 t) t))
    )
)
```

（注意：`:195` 用 `(vl-filename-base blk)` 取出文件名作为 `INSNAME`，与"文件被当作块定义插入、文件名即块名"的官方行为一致。）

### 模式 C：从另一个图形导入块定义（Lee-Mac 风格的"steal/import"）

`ImportBlockV1-2.lsp:3-17` 文件头说明：从选定图形导入块定义，**无需打开外部文件**，导入后按块名插入块参照。

关键步骤 1 — `ImportBlockV1-2.lsp:55-69`：用 ObjectDBX 打开源 DWG，枚举块定义，过滤掉 xref、布局和匿名块，并排除当前图形已有的块：

```lisp
(setq dbx (LM:GetDocumentObject dwg))
...
(vlax-for def (vla-get-blocks dbx)
    (if (and (= :vlax-false (vla-get-isxref   def))
             (= :vlax-false (vla-get-islayout def))
             (not (wcmatch (vla-get-name def) "`**,*|*")))
        (setq lst (cons (vla-get-name def) lst))
    )
)
(not (setq lst (vl-sort (vl-remove-if '(lambda (x) (tblsearch "block" x)) lst) '<)))
```

关键步骤 2 — `ImportBlockV1-2.lsp:97-108`：**把块定义从 DBX 文档复制到当前图形块表**，并用 `vl-catch-all-apply` 包住：

```lisp
(not
    (vl-catch-all-error-p
        (vl-catch-all-apply 'vlax-invoke
            (list dbx 'copyobjects
                (list (LM:getitem (vla-get-blocks dbx) (setq blk (nth (atoi itm) lst))))
                (setq abc (vla-get-blocks doc))     ; <- 目标：当前图形块表
            )
        )
    )
)
(LM:getitem abc blk)
```

关键步骤 3 — `ImportBlockV1-2.lsp:133-162`：`LM:GetDocumentObject` 先在已打开文档列表中按全路径查找，否则创建版本特定的 `objectdbx.axdbdocument.<ver>` 并 `vla-open`，调用者负责释放对象：

```lisp
(if (< (setq vrs (atoi (getvar 'acadver))) 16)
    "objectdbx.axdbdocument"
    (strcat "objectdbx.axdbdocument." (itoa vrs)))
...
(not (vl-catch-all-error-p (vl-catch-all-apply 'vla-open (list dbx dwg))))
```

同类实现还有：

- `CopyBlockDefinitionV1-1.lsp:7-39` — `LM:CopyBlockDefinition`：当前图形 → ObjectDBX 临时文档 → 改名 → 再 `copyobjects` 回当前图形块表，完整复制一个块定义。
- `AddObjectsToBlockV1-2.lsp:123` — `(vla-copyobjects (LM:acdoc) ... )`，把选中对象加入块定义。
- `StealV1-8.lsp:624`、`:679`、`:990`、`:1021` — `ObjectDBX + vla-copyobjects` 批量"偷取"块/图层/标注样式等定义。

## Autodesk 官方说明（交叉验证）

- *InsertBlock Method (ActiveX)*：
  <https://help.autodesk.com/view/OARX/2020/FRA?guid=GUID-17F86FDD-B7FC-4F43-9F16-B4958F73A66D>
  原文： "Inserts a drawing file or a named block that has been defined in the current drawing."；`Name` 参数： "The name of the AutoCAD drawing file or the name of the block to insert. If it is a file name, include the .dwg extension and any path information necessary for AutoCAD to find the file."；Remarks： "Attempting to call the InsertBlock method with an uninitialized Name parameter results in unexpected behavior."
- *About Inserting Blocks (VBA/ActiveX)*（AutoCAD 2026）：
  <https://help.autodesk.com/view/ACD/2026/ENU?guid=GUID-0A650525-85E8-4462-9F46-A1DD18A998F6>
  原文要点：整张图作为块插入时，后续插入引用同一块定义；"If you insert a drawing as a block, the file name is automatically used as the name of the block"；外部图默认以 `(0,0,0)`（INSBASE）为基点；PaperSpace 对象不包含进块定义；"After insertion, the external file's WCS is aligned parallel to the XY plane of the current UCS"。

## 与本次崩溃的相关性（Relevance to our crash）

我们当前的调用 `(vla-InsertBlock modelspace point dwg-path 1.0 1.0 1.0 0.0)` 属于**官方文档明确支持**的形式，且 Lee Mac 本人在 `AutoBlockBreakV1-9.lsp:187` 也这么用。因此，**仅凭"传了 DWG 路径"不能判定它就是 Civil 3D 2027 崩溃的根因**；但是：

1. **传路径不是 Lee Mac 处理"从外部图形反复插入符号"的首选模式。** 他专门写的导入工具（`ImportBlockV1-2.lsp`）刻意避开路径插入，采用"ObjectDBX 导入定义 → 按块名插入"两步法。路径形式每次都会触发 AutoCAD 从文件创建/重建块定义（官方：以文件名命名块、使用源图 INSBASE、只对正 UCS 的 XY 平面对齐），在 Civil 3D 这种重定制环境里更容易触发对象/数据库层面的异常。
2. **Lee-Mac 风格的替代方案：**
   - 启动时（或每个源 DWG 一次）用 `LM:GetDocumentObject` 打开源图，用 `vlax-invoke dbx 'copyobjects <块定义> (vla-get-blocks doc)` 把监测点符号的块定义导入当前图形；用 `tblsearch`/`LM:getitem` 幂等判重。
   - 每个监测点只调用 `(vla-insertblock modelspace pt blockName 1 1 1 0)`，其中 `blockName` 是已导入的块名；避免重复读外部文件。
   - 按 `PtManagerV2-4.lsp:1342` 的做法用 `vl-catch-all-apply` 包住 `vla-InsertBlock`，打印 `vl-catch-all-error-message` 而不是让错误冒泡；按 `ImportBlockV1-2.lsp:99-105` 包住 `copyobjects`。
   - 若必须保留路径插入：`(vl-catch-all-apply ...)`、确保路径含 `.dwg` 且可被 `findfile` 解析（`ImportBlockV1-2.lsp:135`）、源图 INSBASE 设为 (0,0,0)、必要时先设置 UCS。
3. **边界说明：** 本调研只能确定"用法模式"与"官方支持的参数语义"，不能单凭源码证明崩溃的根因；仍需在我们的环境中用分段测试/捕获异常信息定位具体触发点。
