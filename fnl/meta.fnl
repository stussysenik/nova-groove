;; NOVA GROOVE — persistent meta progression (Style Points).
;; Degrades gracefully to a no-op store without Defold's sys API (plain-lua tests).

(fn has-sys [] (and (~= sys nil) (~= sys.save nil)))

(fn load []
  (if (has-sys)
      (let [(ok data) (pcall sys.load (sys.get_save_file :nova_groove :meta))]
        (if (and ok (= (type data) :table))
            {:sp (or data.sp 0) :best (or data.best 0) :runs (or data.runs 0)}
            {:sp 0 :best 0 :runs 0}))
      {:sp 0 :best 0 :runs 0}))

(fn save [meta]
  (when (has-sys)
    (pcall sys.save (sys.get_save_file :nova_groove :meta) meta))
  meta)

(fn earn [meta sp stage]
  (tset meta :sp (+ meta.sp sp))
  (tset meta :runs (+ meta.runs 1))
  (when (> stage meta.best)
    (tset meta :best stage))
  (save meta))

(fn bonus-maxhp [meta]
  (math.min 5 (math.floor (/ (or meta.sp 0) 5))))

{:load load :save save :earn earn "bonus_maxhp" bonus-maxhp}
