;; NOVA GROOVE -- pure game simulation. No Defold APIs: UI = f(state).
;; Data-oriented: one state table; step(state, dt, input) -> events.

(local upgrades (require "main.upgrades"))

(local M {})

(tset M "BPM" 132)
(tset M "BEAT" (/ 60 (. M "BPM")))

(tset M "ARENA_W" 430)
(tset M "ARENA_H" 245)

(local ENEMY_TYPES
  {:drone  {:hp 2  :speed 120 :dmg 1 :r 26 :score 10 :xp 1}
   :rusher {:hp 1  :speed 225 :dmg 1 :r 22 :score 15 :xp 1}
   :brute  {:hp 6  :speed 85  :dmg 2 :r 34 :score 30 :xp 2}})
(tset M "ENEMY_TYPES" ENEMY_TYPES)

(fn clamp [v lo hi]
  (if (< v lo) lo (if (> v hi) hi v)))

(fn max0 [v]
  (if (< v 0) 0 v))

(fn dist2 [ax ay bx by]
  (let [dx (- ax bx) dy (- ay by)]
    (+ (* dx dx) (* dy dy))))

(fn emit [st e]
  (table.insert st.events e))

;; ---------------------------------------------------------------- state --

(tset M "new_state" (fn [?meta-sp]
  {:phase "title"
   :"beat_t" 0
   :"beat" 0
   :"hitstop" 0
   :"player" nil
   :"enemies" []
   :"gems" []
   :"stage" 0
   :"spawn_left" 0
   :"spawn_timer" 0
   :"breather" 0
   :"level" 1
   :"xp" 0
   :"xp_need" 5
   :"score" 0
   :"combo" 0
   :"combo_t" 0
   :"offers" nil
   :"events" []
   :"next_id" 1
   :"meta-sp" (or ?meta-sp 0)
   :"sp_earned" 0
   :"stats" {:"kills" 0}}))

(local new-player
  (fn [st]
    (let [maxhp (clamp (+ 3 (math.floor (/ st.meta-sp 5))) 3 8)]
      {:x 0 :y 0
       :hp maxhp :maxhp maxhp
       :dmg 1 :radius 110 :speed 300 :magnet 130
       :beat_win 0.115
       :dash_cd 0 :dash_t 0 :dash_hits nil
       :inv 0 :atk_anim 0 :hurt_t 0
       :kx 0 :ky 0
       :moving false
       :heal_buf 0
       :up {:power 0 :swift 0 :reach 0 :vitality 0 :magnet 0
            :tempo 0 :thorns 0 :greed 0 :vamp 0 :dashdmg 0}})))

(local begin-stage
  (fn [st n]
    (set st.stage n)
    (set st.spawn_left (+ 4 (* 3 n)))
    (set st.spawn_timer 0.8)
    (set st.breather 0)
    (emit st {:type "stage" :stage n})))

(tset M "start_run" (fn [st]
  (set st.phase "playing")
  (set st.player (new-player st))
  (set st.enemies {})
  (set st.gems {})
  (set st.level 1)
  (set st.xp 0)
  (set st.xp_need 5)
  (set st.score 0)
  (set st.combo 0)
  (set st.combo_t 0)
  (set st.t 0)
  (set st.beat_t 0)
  (set st.beat 0)
  (set st.hitstop 0)
  (set st.stats.kills 0)
  (set st.offers nil)
  (begin-stage st 1)))

;; ---------------------------------------------------------------- combat --

(local hurt-enemy
  (fn [st e dmg kx ky]
    (set e.hp (- e.hp dmg))
    (set e.hurt_t 0.12)
    (set e.kx (+ e.kx kx))
    (set e.ky (+ e.ky ky))
    (when (<= e.hp 0)
      (let [p st.player]
        (set st.stats.kills (+ st.stats.kills 1))
        (set st.score (+ st.score (* e.score (+ 1 (math.floor (/ st.combo 5))))))
        (table.insert st.gems {:id st.next_id :x e.x :y e.y :v (+ e.xp p.up.greed)})
        (set st.next_id (+ st.next_id 1))
        (when (> p.up.vamp 0)
          (set p.heal_buf (+ p.heal_buf (* 0.5 p.up.vamp)))
          (when (and (>= p.heal_buf 1) (< p.hp p.maxhp))
            (set p.heal_buf (- p.heal_buf 1))
            (set p.hp (+ p.hp 1))))
        (set st.hitstop (math.max st.hitstop 0.05))
        (emit st {:type "kill" :x e.x :y e.y})
        (set e.dead true)))))

(local hurt-player
  (fn [st dmg from-x from-y]
    (let [p st.player]
      (when (not (> p.inv 0))
        (set p.hp (- p.hp dmg))
        (set p.inv 0.8)
        (set p.hurt_t 0.3)
        (let [dx (- p.x from-x) dy (- p.y from-y)
              d (math.sqrt (+ (* dx dx) (* dy dy)))]
          (when (> d 0)
            (set p.kx (+ p.kx (* (/ dx d) 260)))
            (set p.ky (+ p.ky (* (/ dy d) 260)))))
        (when (> p.up.thorns 0)
          (each [_ e (ipairs st.enemies)]
            (when (and (not e.dead) (< (dist2 e.x e.y p.x p.y)
                                       (* (+ e.r 30) (+ e.r 30))))
              (hurt-enemy st e p.up.thorns
                          (* (- e.x p.x) 3) (* (- e.y p.y) 3)))))
        (set st.hitstop (math.max st.hitstop 0.09))
        (if (<= p.hp 0)
          (do (set p.hp 0)
              (set st.phase "dead")
              (set st.sp_earned (+ (* st.stage 2) st.level))
              (emit st {:type "death"}))
          (emit st {:type "hurt_player"}))))))

;; ---------------------------------------------------------------- spawn --

(local spawn-pos
  (fn [st]
    (for [_ 1 12]
      (let [x (* (- (* (math.random) 2) 1) (- (. M "ARENA_W") 20))
            y (* (- (* (math.random) 2) 1) (- (. M "ARENA_H") 20))]
        (when (> (dist2 x y st.player.x st.player.y) (* 150 150))
          (return x y))))
    (values (- (. M "ARENA_W") 20) 0)))

(local spawn-enemy
  (fn [st]
    (let [pool [[:drone 5]]]
      (when (>= st.stage 2) (table.insert pool [:rusher 3]))
      (when (>= st.stage 3) (table.insert pool [:brute 2]))
      (var total 0)
      (each [_ w (ipairs pool)]
        (set total (+ total (. w 2))))
      (var pick (math.random total))
      (var kind (. pool 1 1))
      (each [_ w (ipairs pool)]
        (set pick (- pick (. w 2)))
        (when (<= pick 0)
          (set kind (. w 1))
          (break)))
      (let [base (. ENEMY_TYPES kind)
            [x y] (spawn-pos st)]
        (table.insert st.enemies
          {:id st.next_id :type kind
           :x x :y y
           :hp (+ base.hp (math.floor (/ st.stage 2)))
           :speed base.speed :dmg base.dmg :r base.r
           :score base.score :xp base.xp
           :kx 0 :ky 0 :hurt_t 0})
        (set st.next_id (+ st.next_id 1))))))

;; ----------------------------------------------------------------- step --

(tset M "step" (fn [st dt inp]
  (set st.events {})
  (when (not= st.phase "playing")
    (return st.events))
  (when (> st.hitstop 0)
    (set st.hitstop (- st.hitstop dt))
    (return st.events))
  (set st.t (+ st.t dt))
  (set st.beat_t (+ st.beat_t dt))
  (when (>= st.beat_t (. M "BEAT"))
    (set st.beat_t (- st.beat_t (. M "BEAT")))
    (set st.beat (+ st.beat 1)))

  (let [p st.player]
    (set p.dash_cd (max0 (- p.dash_cd dt)))
    (set p.inv (max0 (- p.inv dt)))
    (set p.atk_anim (max0 (- p.atk_anim dt)))
    (set p.hurt_t (max0 (- p.hurt_t dt)))
    (set st.combo_t (- st.combo_t dt))
    (when (<= st.combo_t 0)
      (set st.combo 0))

    ;; dash
    (when (and inp.dash (<= p.dash_cd 0))
      (set p.dash_t 0.13)
      (set p.dash_cd 0.7)
      (set p.inv (math.max p.inv 0.2))
      (set p.dash_hits {})
      (emit st {:type "dash"}))
    (var speed (* p.speed (+ 1 (* 0.12 p.up.swift))))
    (when (> p.dash_t 0)
      (set p.dash_t (- p.dash_t dt))
      (set speed (* speed 3.2)))

    ;; movement
    (let [mx (or inp.mx 0)
          my (or inp.my 0)
          nx (+ p.x (* (+ (* mx speed) p.kx) dt))
          ny (+ p.y (* (+ (* my speed) p.ky) dt))]
      (set p.x (clamp nx (- (. M "ARENA_W")) (. M "ARENA_W")))
      (set p.y (clamp ny (- (. M "ARENA_H")) (. M "ARENA_H")))
      (set p.kx (* p.kx (math.exp (* -8 dt))))
      (set p.ky (* p.ky (math.exp (* -8 dt))))
      (set p.moving (or (not= mx 0) (not= my 0))))

    ;; dash contact damage
    (when (and (> p.dash_t 0) (> p.up.dashdmg 0))
      (each [_ e (ipairs st.enemies)]
        (when (and (not e.dead)
                   (not (. (or p.dash_hits {}) e.id))
                   (< (dist2 e.x e.y p.x p.y)
                      (* (+ e.r 26) (+ e.r 26))))
          (tset p.dash_hits e.id true)
          (hurt-enemy st e (+ p.dmg p.up.power)
                      (* (- e.x p.x) 4) (* (- e.y p.y) 4)))))

    ;; rhythm attack
    (when inp.attack
      (let [off (math.min st.beat_t (- (. M "BEAT") st.beat_t))
            win (* p.beat_win (+ 1 (* 0.33 p.up.tempo)))
            on-beat (<= off win)]
        (if on-beat
          (do (set st.combo (+ st.combo 1))
              (set st.combo_t 2.4)
              (emit st {:type "onbeat" :combo st.combo}))
          (do (set st.combo 0)
              (emit st {:type "offbeat"})))
        (set p.atk_anim 0.28)
        (var dmg (+ p.dmg p.up.power))
        (when (not on-beat)
          (set dmg (math.max 1 (math.floor (/ dmg 2)))))
        (let [rad (* p.radius (+ 1 (* 0.18 p.up.reach)))]
          (each [_ e (ipairs st.enemies)]
            (when (and (not e.dead)
                       (< (dist2 e.x e.y p.x p.y)
                          (* (+ rad e.r) (+ rad e.r))))
              (let [dx (- e.x p.x) dy (- e.y p.y)
                    d (math.sqrt (+ (* dx dx) (* dy dy)))
                    k (if (> d 0) (/ 420 d) 420)]
                (hurt-enemy st e dmg
                            (* dx k) (* dy k))))))
        (emit st {:type "attack" :x p.x :y p.y :on on-beat})))

    ;; enemies
    (each [_ e (ipairs st.enemies)]
      (when (not e.dead)
        (set e.hurt_t (max0 (- e.hurt_t dt)))
        (var vx 0)
        (var vy 0)
        (let [dx (- p.x e.x)
              dy (- p.y e.y)
              d (math.sqrt (+ (* dx dx) (* dy dy)))
              es (* e.speed (+ 1 (* 0.03 st.stage)))]
          (when (> d 1)
            (set vx (* (/ dx d) es))
            (set vy (* (/ dy d) es)))
          (each [_ o (ipairs st.enemies)]
            (when (and (not= o e) (not o.dead))
              (let [ox (- e.x o.x)
                    oy (- e.y o.y)
                    od (math.sqrt (+ (* ox ox) (* oy oy)))
                    min-d (+ e.r o.r)]
                (when (and (> od 0) (< od min-d))
                  (set vx (+ vx (* (/ ox od) (- min-d od) 6)))
                  (set vy (+ vy (* (/ oy od) (- min-d od) 6))))))))
        (set e.x (clamp (+ e.x (* (+ vx e.kx) dt))
                         (- (. M "ARENA_W")) (. M "ARENA_W")))
        (set e.y (clamp (+ e.y (* (+ vy e.ky) dt))
                         (- (. M "ARENA_H")) (. M "ARENA_H")))
        (set e.kx (* e.kx (math.exp (* -6 dt))))
        (set e.ky (* e.ky (math.exp (* -6 dt))))
        (when (< d (+ e.r 20))
          (hurt-player st e.dmg e.x e.y)
          (when (not= st.phase "playing")
            (return st.events)))))

    ;; gems: magnet + pickup
    (each [_ g (ipairs st.gems)]
      (when (not g.got)
        (let [dx (- p.x g.x) dy (- p.y g.y)
              d (math.sqrt (+ (* dx dx) (* dy dy)))]
          (when (and (< d p.magnet) (> d 1))
            (set g.x (+ g.x (* (/ dx d) 520 dt)))
            (set g.y (+ g.y (* (/ dy d) 520 dt))))
          (when (< d 28)
            (set g.got true)
            (set st.xp (+ st.xp g.v))
            (set st.score (+ st.score 2))
            (emit st {:type "pickup"})))))

    ;; compact arrays (rebuild, never splice)
    (let [live []]
      (each [_ e (ipairs st.enemies)]
        (when (not e.dead) (table.insert live e)))
      (set st.enemies live))
    (let [live []]
      (each [_ g (ipairs st.gems)]
        (when (not g.got) (table.insert live g)))
      (set st.gems live))

    ;; level up -> draft
    (when (>= st.xp st.xp_need)
      (set st.xp (- st.xp st.xp_need))
      (set st.level (+ st.level 1))
      (set st.xp_need (+ 5 (* (- st.level 1) 3)))
      (set st.phase "draft")
      (set st.offers (upgrades.roll p.up))
      (emit st {:type "levelup" :level st.level})
      (return st.events))

    ;; stage flow
    (if (> st.spawn_left 0)
      (do (set st.spawn_timer (- st.spawn_timer dt))
          (when (<= st.spawn_timer 0)
            (set st.spawn_timer (math.max 0.35 (- 1.5 (* 0.08 st.stage))))
            (set st.spawn_left (- st.spawn_left 1))
            (spawn-enemy st)))
      (when (= #st.enemies 0)
        (set st.breather (+ st.breather dt))
        (when (>= st.breather 1.2)
          (set st.score (+ st.score (* 100 st.stage)))
          (begin-stage st (+ st.stage 1))))))

  st.events))

(tset M "choose_upgrade" (fn [st idx]
  (when (or (not= st.phase "draft") (not st.offers) (not (. st.offers idx)))
    (return false))
  (upgrades.apply st.player (. st.offers idx))
  (set st.offers nil)
  (set st.phase "playing")
  true))

M
