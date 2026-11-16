;; NOVA GROOVE — upgrade draft pool. Pure data + pure functions.

(local POOL
  [{:id :power    :name "POWER MOVE"      :desc "+1 attack damage"}
   {:id :swift    :name "FAST FEET"       :desc "+12% move speed"}
   {:id :reach    :name "STAGE PRESENCE"  :desc "+18% attack radius"}
   {:id :vitality :name "ENCORE VITALITY" :desc "+1 max HP, heal 1"}
   {:id :magnet   :name "FAN MAGNET"      :desc "+45 gem pickup range"}
   {:id :tempo    :name "DOUBLE TIME"     :desc "+33% on-beat window"}
   {:id :thorns   :name "COUNTER SPIN"    :desc "attackers take 1 damage"}
   {:id :greed    :name "HEADLINER"       :desc "gems worth +1 XP"}
   {:id :vamp     :name "CROWD SURGE"     :desc "kills heal you faster"}
   {:id :dashdmg  :name "SLIDE TACKLE"    :desc "dash damages enemies"}
   {:id :fury     :name "FURY"            :desc "+15% combo damage"}
   {:id :frost    :name "FROST TOUCH"     :desc "slow enemies on hit"}
   {:id :chain    :name "CHAIN LIGHTNING"  :desc "attacks chain to +1 enemy"}
   {:id :regen    :name "REGEN"           :desc "heal 1 HP every 10s"}
   {:id :luck     :name "LUCKY STRIKE"    :desc "5% chance for 3x damage"}
   {:id :multikill :name "MULTIKILL"      :desc "kills reduce dash cooldown"}
   {:id :timestop :name "TIME STOP"      :desc "on-beat attacks freeze 0.2s"}
   {:id :afterimage :name "AFTERIMAGE"    :desc "dash leaves a damaging clone"}])

(local MAX {:power 6 :swift 5 :reach 5 :vitality 4 :magnet 4
            :tempo 3 :thorns 2 :greed 3 :vamp 2 :dashdmg 1
            :fury 4 :frost 3 :chain 2 :regen 3
            :luck 3 :multikill 2 :timestop 1 :afterimage 2})

(fn available [up]
  (local out [])
  (each [_ def (ipairs POOL)]
    (when (< (or (. up def.id) 0) (. MAX def.id))
      (table.insert out def)))
  out)

(fn roll [up rng]
  (local rand (or rng math.random))
  (local pool (available up))
  (local offers [])
  (for [_ 1 3]
    (when (> (length pool) 0)
      (local j (rand (length pool)))
      (table.insert offers (. pool j))
      (table.remove pool j)))
  offers)

(fn apply [p def]
  (tset p :up def.id (+ (or (. p.up def.id) 0) 1))
  (if (= def.id :vitality)
      (do (tset p :maxhp (+ p.maxhp 1))
          (tset p :hp (math.min (+ p.hp 1) p.maxhp)))
      (= def.id :magnet)
      (tset p :magnet (+ p.magnet 45))))

{:available available :roll roll :apply apply :pool POOL :max MAX}
