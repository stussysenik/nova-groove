;; Persistent meta progression (Style Points). Degrades gracefully
;; to a no-op store when Defold's sys API is absent (plain-lua tests).

(local M {})

(tset M "has-sys" (fn []
  (and sys (~= sys.save nil))))

(tset M "load" (fn []
  (if ((. M "has-sys"))
    (let [result [(pcall sys.load (sys.get_save_file "nova_groove" "meta"))]
          ok (. result 1)
          data (. result 2)]
      (if (and ok (= (type data) "table"))
        {:sp (or data.sp 0) :best (or data.best 0) :runs (or data.runs 0)}
        {:sp 0 :best 0 :runs 0}))
    {:sp 0 :best 0 :runs 0})))

(tset M "save" (fn [meta]
  (when ((. M "has-sys"))
    (pcall sys.save (sys.get_save_file "nova_groove" "meta") meta))
  meta))

(tset M "earn" (fn [meta sp stage]
  (set meta.sp (+ meta.sp sp))
  (set meta.runs (+ meta.runs 1))
  (when (> stage meta.best)
    (set meta.best stage))
  ((. M "save") meta)))

(tset M "bonus_maxhp" (fn [meta]
  (math.min 5 (math.floor (/ (or meta.sp 0) 5)))))

M
