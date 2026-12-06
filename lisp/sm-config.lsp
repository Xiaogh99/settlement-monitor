;;; sm-config.lsp --- codes and paths for the monitoring-point layout plugin.
;;; Pure data. No VLA dependency.

(setq *sm:block-dir*   "C:/Users/xiao/projects/settlement-monitor/blocks"
      *sm:point-csv*  "C:/Users/xiao/projects/settlement-monitor/samples/points.csv"
      *sm:rule-csv*   "C:/Users/xiao/projects/settlement-monitor/rules/rules.csv"
      *sm:block-prefix* "SM-"
      *sm:layer-prefix* "MON-"
      *sm:sep*        ";"
      *sm:attr-id*    "ID"
      *sm:attr-projects* "PROJECTS")

;; 监测对象 (spec 2.1.7, appendix A)
(setq *sm:objects*
  '(("GW" . "地下水") ("FG" . "地基与场地") ("SL" . "边坡")
    ("PV" . "道面") ("BR" . "桥梁") ("UT" . "下穿通道")
    ("BL" . "建筑物") ("OT" . "其他")))

;; 监测项目
(setq *sm:projects*
  '(("SS" . "表面沉降") ("DS" . "分层沉降") ("OS" . "原地基沉降")
    ("HD" . "水平位移") ("VD" . "竖向位移") ("DH" . "深层水平位移")
    ("WL" . "地下水位") ("PP" . "孔隙水压力") ("TP" . "温度")
    ("ST" . "应变") ("VB" . "振动") ("CR" . "裂缝")
    ("WC" . "含水率") ("FR" . "冻胀融沉") ("SF" . "坡面位移")
    ("RA" . "降雨") ("EW" . "墙面位移") ("IT" . "倾斜")
    ("EP" . "土压力") ("RS" . "筋材应变") ("AX" . "锚杆轴力")
    ("NC" . "净空收敛") ("RP" . "围岩压力") ("DF" . "建筑物变形")))

;; 角色 (spec 9.2.1)
(setq *sm:roles*
  '(("REF" . "基准点") ("WP" . "工作基点") ("M" . "监测点")))

(defun sm:code-p (code table)
  (and code (assoc code table)))

(defun sm:code-name (code table / p)
  (if (setq p (assoc code table)) (cdr p) code))
