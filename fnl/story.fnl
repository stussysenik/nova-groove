;; NOVA GROOVE — Breakdance Story Mode. A narrative campaign through the
;; world of street dance. Each chapter is a different style/crew battle.
;; Pure sim: UI = f(state). No Defold APIs.

;; ---------------------------------------------------------------- dance styles --

(local styles {
  :breaking {:name "BREAKING" :color :magenta
             :desc "Power moves, freezes, footwork — the foundation"
             :moves ["windmill" "flare" "headspin" "freeze" "flare-to-freeze"]}
  :popping {:name "POPPING" :color :cyan
            :desc "Hit, wave, robot — isolations and contractions"
            :moves ["hit" "wave" "robot" "tutting" "glide"]}
  :locking {:name "LOCKING" :color :yellow
            :desc "Lock, point, pace — funky pauses and grooves"
            :moves ["lock" "point" "pacing" "scooby-dog" "stop-and-go"]}
  :hiphop {:name "HIP HOP" :color :green
           :desc "Freestyle, groove, swag — the culture's heartbeat"
           :moves ["groove" "bounce" "rock" "jack" "renegade"]}
  :house {:name "HOUSE" :color :orange
          :desc "Jacking, footwork, lofting — dance floor energy"
          :moves ["jack" "footwork" "lofting" "heeling" "skating"]}
  :waacking {:name "WAACKING" :color :pink
             :desc "Whack, pose, arm grooves — disco fire"
             :moves ["whack" "pose" "arm-wave" "spin-pose" "dramatic"]}})

;; ---------------------------------------------------------------- crews --

(local crews {
  :spinkers {:name "THE SPINKERS" :style :breaking
             :desc "Old school b-boys from the Bronx, masters of power"
             :members ["KANO" "STORM" "NENNI"]
             :taunt "You spin like a broken record, kid."}
  :funk_chexs {:name "FUNK CHEX" :style :locking
               :desc "Lockers from LA, they put the fun in funk"
               :members ["CAMPBELLLOCK" "DOUG" "OG"]
               :taunt "Lock up! You ain't got no pace."}
  :electric_boogaloo {:name "ELECTRIC BOOGALOO" :style :popping
                      :desc "Poppers from Fresno, hit like lightning"
                      :members ["POPPIN PETE" "SKEETER RABBIT" "MR. WIGGLES"]
                      :taunt "You're soft. We hit different."}
  :beats_kings {:name "BEATS KINGS" :style :hiphop
                :desc "Freestylers who read the room like a book"
                :members ["JIGGY" "PAUSE" "SWAY"]
                :taunt "No flavor. Step up or step off."}
  :floor_lords {:name "FLOOR LORDS" :style :house
                :desc "House heads from Chicago, floor is their religion"
                :members ["JESSE SAID" "MOJO" "LYRICAL"]
                :taunt "Can you jack? Didn't think so."}
  :glamour_guns {:name "GLAMOUR GUNS" :style :waacking
                 :desc "Waackers from the disco era, pure drama"
                 :members ["TYNICE" "VEE" "CANDY"]
                 :taunt "Honey, you can't whack."}})

;; ---------------------------------------------------------------- chapters --

;; Each chapter is a dance battle with a crew. Win by depleting their stamina.
(local chapters [
  {:name "THE BLOCK PARTY"
   :desc "Your first jam. The Spinkers want to test the new kid."
   :crew :spinkers
   :bpm 95
   :bars 16
   :enemy-stamina 80
   :reward {:sp 5 :unlock :windmill}}
  {:name "LOCKERS LANE"
   :desc "Funk Chex run this corner. Show them you can lock."
   :crew :funk_chexs
   :bpm 100
   :bars 20
   :enemy-stamina 120
   :reward {:sp 8 :unlock :lock}}
  {:name "ELECTRIC ZONE"
   :desc "The Electric Boogaloo challenge you to a popping battle."
   :crew :electric_boogaloo
   :bpm 110
   :bars 24
   :enemy-stamina 160
   :reward {:sp 12 :unlock :hit}}
  {:name "BEATS AVENUE"
   :desc "Beats Kings don't battle anyone without swagger."
   :crew :beats_kings
   :bpm 120
   :bars 28
   :enemy-stamina 200
   :reward {:sp 15 :unlock :groove}}
  {:name "HOUSE OF JACK"
   :desc "Floor Lords welcome you to their house. Don't disrespect it."
   :crew :floor_lords
   :bpm 128
   :bars 32
   :enemy-stamina 250
   :reward {:sp 20 :unlock :jack}}
  {:name "GLAMOUR FINALE"
   :desc "The Glamour Guns. One battle to rule them all."
   :crew :glamour_guns
   :bpm 140
   :bars 40
   :enemy-stamina 320
   :reward {:sp 30 :unlock :whack}}])

;; ---------------------------------------------------------------- moves --

(local moves {
  ;; Breaking
  :windmill {:name "WINDMILL" :style :breaking :power 8 :cost 3
             :desc "Continuous spin on the back"}
  :flare {:name "FLARE" :style :breaking :power 7 :cost 3
          :desc "A gymnastics-inspired leg swing"}
  :headspin {:name "HEADSPIN" :style :breaking :power 10 :cost 5
             :desc "Spin on your head — maximum power"}
  :freeze {:name "FREEZE" :style :breaking :power 6 :cost 2
           :desc "Stop dead in a stylish pose"}
  :power_move {:name "POWER MOVE" :style :breaking :power 9 :cost 4
               :desc "Any spinning power move combo"}
  ;; Popping
  :hit {:name "HIT" :style :popping :power 5 :cost 2
        :desc "Sharp muscle contraction"}
  :wave {:name "WAVE" :style :popping :power 4 :cost 2
         :desc "Flowing wave through the body"}
  :robot {:name "ROBOT" :style :popping :power 3 :cost 1
          :desc "Mechanical isolations"}
  :tutting {:name "TUTTING" :style :popping :power 6 :cost 3
            :desc "Geometric arm patterns"}
  :glide {:name "GLIDE" :style :popping :power 4 :cost 2
          :desc "Smooth floating footwork"}
  ;; Locking
  :lock {:name "LOCK" :style :locking :power 5 :cost 2
         :desc "The signature pause"}
  :point {:name "POINT" :style :locking :power 3 :cost 1
          :desc "Point at your opponent"}
  :pacing {:name "PACING" :style :locking :power 4 :cost 2
           :desc "Walking with attitude"}
  :scooby_dog {:name "SCOOBY DOG" :style :locking :power 6 :cost 3
               :desc "The funky knee-knock"}
  ;; Hip Hop
  :groove {:name "GROOVE" :style :hiphop :power 4 :cost 1
           :desc "Feel the beat, move your body"}
  :bounce {:name "BOUNCE" :style :hiphop :power 3 :cost 1
           :desc "The essential hip hop bounce"}
  :rock {:name "ROCK" :style :hiphop :power 4 :cost 2
         :desc "Rocking with attitude"}
  :jack {:name "JACK" :style :hiphop :power 6 :cost 3
         :desc "Jacking your body to the beat"}
  :renegade {:name "RENEGADE" :style :hiphop :power 7 :cost 3
             :desc "Standing groove with attitude"}
  ;; House
  :footwork {:name "FOOTWORK" :style :house :power 6 :cost 3
             :desc "Fast, intricate footwork"}
  :lofting {:name "LOFTING" :style :house :power 5 :cost 2
            :desc "Floating, ethereal movement"}
  :heeling {:name "HEELING" :style :house :power 7 :cost 3
            :desc "Dancing on your heels"}
  ;; Waacking
  :whack {:name "WHACK" :style :waacking :power 7 :cost 3
          :desc "Fast arm movements with attitude"}
  :pose {:name "POSE" :style :waacking :power 5 :cost 2
         :desc "Striking a dramatic pose"}
  :arm_wave {:name "ARM WAVE" :style :waacking :power 6 :cost 3
             :desc "Flowing arm movements"}})

;; ---------------------------------------------------------------- state --

(fn emit [st e] (table.insert (. st :events) e))

(fn new-state [meta-sp]
  {:phase :story_select
   :mode :story
   :meta-sp (or meta-sp 0)
   :t 0
   :beat-t 0
   :bpm 100
   :beat 0
   :chapter-idx 1
   :player-stamina 100
   :player-max-stamina 100
   :player-energy 0
   :enemy-stamina 0
   :enemy-max-stamina 0
   :combo 0
   :combo-t 0
   :score 0
   :bars-left 0
   :total-bars 0
   :current-crew nil
   :last-move nil
   :last-move-t 0
   :enemy-move nil
   :enemy-move-t 0
   :events []
   :next-id 1
   :unlocked [:freeze :groove :bounce :lock :hit :pose]
   :result nil
   :dialog nil
   :dialog-t 0})

;; ---------------------------------------------------------------- flow --

(fn start-chapter [st idx]
  (local ch (. chapters idx))
  (tset st :chapter-idx idx)
  (tset st :phase :story_battle)
  (tset st :t 0)
  (tset st :beat-t 0)
  (tset st :beat 0)
  (tset st :bpm ch.bpm)
  (tset st :player-stamina 100)
  (tset st :player-max-stamina 100)
  (tset st :player-energy 0)
  (tset st :enemy-stamina ch.enemy-stamina)
  (tset st :enemy-max-stamina ch.enemy-stamina)
  (tset st :combo 0)
  (tset st :combo-t 0)
  (tset st :score 0)
  (tset st :bars-left ch.bars)
  (tset st :total-bars ch.bars)
  (tset st :current-crew ch.crew)
  (tset st :last-move nil)
  (tset st :last-move-t 0)
  (tset st :enemy-move nil)
  (tset st :enemy-move-t 0)
  (tset st :result nil)
  (tset st :dialog (. (. crews ch.crew) :taunt))
  (tset st :dialog-t 2.0)
  (emit st {:type :chapter_start :chapter idx :crew ch.crew}))

(fn use-move [st move-id]
  "Player performs a move. Returns true if successful."
  (local m (. moves move-id))
  (when (and m (<= m.cost st.player-energy))
    (tset st :player-energy (- st.player-energy m.cost))
    (tset st :enemy-stamina (- st.enemy-stamina m.power))
    (tset st :combo (+ st.combo 1))
    (tset st :combo-t 2.0)
    (tset st :last-move move-id)
    (tset st :last-move-t 0.5)
    (tset st :score (+ st.score (* m.power (+ 1 (math.floor (/ st.combo 3))))))
    (when (<= st.enemy-stamina 0)
      (tset st :enemy-stamina 0)
      (tset st :phase :story_win)
      (tset st :result :win)
      (emit st {:type :battle_win :chapter st.chapter-idx}))
    (emit st {:type :player_move :move move-id :power m.power})
    true))

(fn enemy-attack [st]
  "Enemy crew attacks — player loses stamina."
  (local crew (. crews st.current-crew))
  (local style-key (. crew :style))
  (local style (. styles style-key))
  (local move-ids (. style :moves))
  (local move-id (. move-ids (+ (math.floor (* (math.random) (length move-ids))) 1)))
  (local m (. moves move-id))
  (when m
    (tset st :player-stamina (- st.player-stamina m.power))
    (tset st :enemy-move move-id)
    (tset st :enemy-move-t 0.5)
    (when (<= st.player-stamina 0)
      (tset st :player-stamina 0)
      (tset st :phase :story_lose)
      (tset st :result :lose)
      (emit st {:type :battle_lose :chapter st.chapter-idx}))
    (emit st {:type :enemy_move :move move-id :power m.power})))

;; ---------------------------------------------------------------- step --

(fn step-story [st dt]
  (tset st :t (+ st.t dt))
  (tset st :beat-t (+ st.beat-t dt))
  (local beat-dur (/ 60 st.bpm))
  (when (>= st.beat-t beat-dur)
    (tset st :beat-t (- st.beat-t beat-dur))
    (tset st :beat (+ st.beat 1))
    ;; on each beat, gain energy
    (tset st :player-energy (math.min 10 (+ st.player-energy 1)))
    ;; enemy attacks on some beats
    (when (= 0 (% st.beat 4))
      (enemy-attack st)))
  (tset st :combo-t (- st.combo-t dt))
  (when (<= st.combo-t 0)
    (tset st :combo 0))
  (tset st :last-move-t (- st.last-move-t dt))
  (tset st :enemy-move-t (- st.enemy-move-t dt))
  (when (> st.dialog-t 0)
    (tset st :dialog-t (- st.dialog-t dt)))
  ;; bars count down on every 4th beat
  (when (and (= 0 (% st.beat 4)) (> st.beat 0))
    (tset st :bars-left (math.max 0 (- st.bars-left 1)))
    (when (<= st.bars-left 0)
      (if (> st.player-stamina st.enemy-stamina)
          (do (tset st :phase :story_win)
              (tset st :result :win)
              (emit st {:type :battle_win :chapter st.chapter-idx}))
          (do (tset st :phase :story_lose)
              (tset st :result :lose)
              (emit st {:type :battle_lose :chapter st.chapter-idx})))))
  (. st :events))

(fn step [st dt]
  (tset st :events [])
  (if (= st.phase :story_battle)
      (step-story st dt)
      (. st :events)))

;; ---------------------------------------------------------------- exports --

{:styles styles
 :crews crews
 :chapters chapters
 :moves moves
 :new-state new-state
 :start-chapter start-chapter
 :use-move use-move
 :step step}
