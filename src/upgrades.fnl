;; Upgrade draft pool. Pure data + pure functions.

(local M {})

(tset M "POOL"
  [{:id "power"    :name "POWER MOVE"      :desc "+1 attack damage"}
   {:id "swift"    :name "FAST FEET"       :desc "+12% move speed"}
   {:id "reach"    :name "STAGE PRESENCE"  :desc "+18% attack radius"}
   {:id "vitality" :name "ENCORE VITALITY" :desc "+1 max HP, heal 1"}
   {:id "magnet"   :name "FAN MAGNET"      :desc "+45 gem pickup range"}
   {:id "tempo"    :name "DOUBLE TIME"     :desc "+33% on-beat window"}
   {:id "thorns"   :name "COUNTER SPIN"    :desc "attackers take 1 damage"}
   {:id "greed"    :name "HEADLINER"       :desc "gems worth +1 XP"}
   {:id "vamp"     :name "CROWD SURGE"     :desc "kills heal you faster"}
   {:id "dashdmg"  :name "SLIDE TACKLE"    :desc "dash damages enemies"}])

(tset M "MAX"
  {:power 6 :swift 5 :reach 5 :vitality 4 :magnet 4
   :tempo 3 :thorns 2 :greed 3 :vamp 2 :dashdmg 1})

(tset M "available" (fn [up]
  (var out [])
  (each [_ def (ipairs (. M "POOL"))]
    (when (< (or (. up def.id) 0) (. (. M "MAX") def.id))
      (table.insert out def)))
  out))

(tset M "roll" (fn [up ?rng]
  (let [?rng (or ?rng math.random)
        pool ((. M "available") up)
        offers []]
    (for [_ 1 3]
      (if (= #pool 0) (break))
      (let [i (?rng (#pool))]
        (table.insert offers (. pool i))
        (table.remove pool i)))
    offers)))

(tset M "apply" (fn [p def]
  (set (. p.up def.id) (+ (or (. p.up def.id) 0) 1))
  (when (= def.id "vitality")
    (set p.maxhp (+ p.maxhp 1))
    (set p.hp (math.min (+ p.hp 1) p.maxhp)))
  (when (= def.id "magnet")
    (set p.magnet (+ p.magnet 45)))))

M
