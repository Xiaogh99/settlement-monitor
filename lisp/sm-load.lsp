;;; sm-load.lsp --- load order matters: config, pure logic, CAD layer, commands.

(setq *sm:lisp-dir* "C:/Users/xiao/projects/settlement-monitor/lisp/")

(load (strcat *sm:lisp-dir* "sm-config.lsp"))
(load (strcat *sm:lisp-dir* "sm-util.lsp"))
(load (strcat *sm:lisp-dir* "sm-csv.lsp"))
(load (strcat *sm:lisp-dir* "sm-domain.lsp"))
(load (strcat *sm:lisp-dir* "sm-groups.lsp"))
(load (strcat *sm:lisp-dir* "sm-rules.lsp"))
(load (strcat *sm:lisp-dir* "sm-blocks.lsp"))
(load (strcat *sm:lisp-dir* "sm-render.lsp"))
(load (strcat *sm:lisp-dir* "sm-main.lsp"))

(princ "\nMonitoring-point layout plugin loaded.")
(princ "\nCommands: SMIMPORT SMVALIDATE SMMOVE SMPROJECT SMCOUNT")
(princ)
