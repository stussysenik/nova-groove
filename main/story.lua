local styles = {breaking = {name = "BREAKING", color = "magenta", desc = "Power moves, freezes, footwork \226\128\148 the foundation", moves = {"windmill", "flare", "headspin", "freeze", "flare-to-freeze"}}, popping = {name = "POPPING", color = "cyan", desc = "Hit, wave, robot \226\128\148 isolations and contractions", moves = {"hit", "wave", "robot", "tutting", "glide"}}, locking = {name = "LOCKING", color = "yellow", desc = "Lock, point, pace \226\128\148 funky pauses and grooves", moves = {"lock", "point", "pacing", "scooby-dog", "stop-and-go"}}, hiphop = {name = "HIP HOP", color = "green", desc = "Freestyle, groove, swag \226\128\148 the culture's heartbeat", moves = {"groove", "bounce", "rock", "jack", "renegade"}}, house = {name = "HOUSE", color = "orange", desc = "Jacking, footwork, lofting \226\128\148 dance floor energy", moves = {"jack", "footwork", "lofting", "heeling", "skating"}}, waacking = {name = "WAACKING", color = "pink", desc = "Whack, pose, arm grooves \226\128\148 disco fire", moves = {"whack", "pose", "arm-wave", "spin-pose", "dramatic"}}}
local crews = {spinkers = {name = "THE SPINKERS", style = "breaking", desc = "Old school b-boys from the Bronx, masters of power", members = {"KANO", "STORM", "NENNI"}, taunt = "You spin like a broken record, kid."}, funk_chexs = {name = "FUNK CHEX", style = "locking", desc = "Lockers from LA, they put the fun in funk", members = {"CAMPBELLLOCK", "DOUG", "OG"}, taunt = "Lock up! You ain't got no pace."}, electric_boogaloo = {name = "ELECTRIC BOOGALOO", style = "popping", desc = "Poppers from Fresno, hit like lightning", members = {"POPPIN PETE", "SKEETER RABBIT", "MR. WIGGLES"}, taunt = "You're soft. We hit different."}, beats_kings = {name = "BEATS KINGS", style = "hiphop", desc = "Freestylers who read the room like a book", members = {"JIGGY", "PAUSE", "SWAY"}, taunt = "No flavor. Step up or step off."}, floor_lords = {name = "FLOOR LORDS", style = "house", desc = "House heads from Chicago, floor is their religion", members = {"JESSE SAID", "MOJO", "LYRICAL"}, taunt = "Can you jack? Didn't think so."}, glamour_guns = {name = "GLAMOUR GUNS", style = "waacking", desc = "Waackers from the disco era, pure drama", members = {"TYNICE", "VEE", "CANDY"}, taunt = "Honey, you can't whack."}}
local chapters = {{name = "THE BLOCK PARTY", desc = "Your first jam. The Spinkers want to test the new kid.", crew = "spinkers", bpm = 95, bars = 16, ["enemy-stamina"] = 80, reward = {sp = 5, unlock = "windmill"}}, {name = "LOCKERS LANE", desc = "Funk Chex run this corner. Show them you can lock.", crew = "funk_chexs", bpm = 100, bars = 20, ["enemy-stamina"] = 120, reward = {sp = 8, unlock = "lock"}}, {name = "ELECTRIC ZONE", desc = "The Electric Boogaloo challenge you to a popping battle.", crew = "electric_boogaloo", bpm = 110, bars = 24, ["enemy-stamina"] = 160, reward = {sp = 12, unlock = "hit"}}, {name = "BEATS AVENUE", desc = "Beats Kings don't battle anyone without swagger.", crew = "beats_kings", bpm = 120, bars = 28, ["enemy-stamina"] = 200, reward = {sp = 15, unlock = "groove"}}, {name = "HOUSE OF JACK", desc = "Floor Lords welcome you to their house. Don't disrespect it.", crew = "floor_lords", bpm = 128, bars = 32, ["enemy-stamina"] = 250, reward = {sp = 20, unlock = "jack"}}, {name = "GLAMOUR FINALE", desc = "The Glamour Guns. One battle to rule them all.", crew = "glamour_guns", bpm = 140, bars = 40, ["enemy-stamina"] = 320, reward = {sp = 30, unlock = "whack"}}}
local moves = {windmill = {name = "WINDMILL", style = "breaking", power = 8, cost = 3, desc = "Continuous spin on the back"}, flare = {name = "FLARE", style = "breaking", power = 7, cost = 3, desc = "A gymnastics-inspired leg swing"}, headspin = {name = "HEADSPIN", style = "breaking", power = 10, cost = 5, desc = "Spin on your head \226\128\148 maximum power"}, freeze = {name = "FREEZE", style = "breaking", power = 6, cost = 2, desc = "Stop dead in a stylish pose"}, power_move = {name = "POWER MOVE", style = "breaking", power = 9, cost = 4, desc = "Any spinning power move combo"}, hit = {name = "HIT", style = "popping", power = 5, cost = 2, desc = "Sharp muscle contraction"}, wave = {name = "WAVE", style = "popping", power = 4, cost = 2, desc = "Flowing wave through the body"}, robot = {name = "ROBOT", style = "popping", power = 3, cost = 1, desc = "Mechanical isolations"}, tutting = {name = "TUTTING", style = "popping", power = 6, cost = 3, desc = "Geometric arm patterns"}, glide = {name = "GLIDE", style = "popping", power = 4, cost = 2, desc = "Smooth floating footwork"}, lock = {name = "LOCK", style = "locking", power = 5, cost = 2, desc = "The signature pause"}, point = {name = "POINT", style = "locking", power = 3, cost = 1, desc = "Point at your opponent"}, pacing = {name = "PACING", style = "locking", power = 4, cost = 2, desc = "Walking with attitude"}, scooby_dog = {name = "SCOOBY DOG", style = "locking", power = 6, cost = 3, desc = "The funky knee-knock"}, groove = {name = "GROOVE", style = "hiphop", power = 4, cost = 1, desc = "Feel the beat, move your body"}, bounce = {name = "BOUNCE", style = "hiphop", power = 3, cost = 1, desc = "The essential hip hop bounce"}, rock = {name = "ROCK", style = "hiphop", power = 4, cost = 2, desc = "Rocking with attitude"}, jack = {name = "JACK", style = "hiphop", power = 6, cost = 3, desc = "Jacking your body to the beat"}, renegade = {name = "RENEGADE", style = "hiphop", power = 7, cost = 3, desc = "Standing groove with attitude"}, footwork = {name = "FOOTWORK", style = "house", power = 6, cost = 3, desc = "Fast, intricate footwork"}, lofting = {name = "LOFTING", style = "house", power = 5, cost = 2, desc = "Floating, ethereal movement"}, heeling = {name = "HEELING", style = "house", power = 7, cost = 3, desc = "Dancing on your heels"}, whack = {name = "WHACK", style = "waacking", power = 7, cost = 3, desc = "Fast arm movements with attitude"}, pose = {name = "POSE", style = "waacking", power = 5, cost = 2, desc = "Striking a dramatic pose"}, arm_wave = {name = "ARM WAVE", style = "waacking", power = 6, cost = 3, desc = "Flowing arm movements"}}
local function emit(st, e)
  return table.insert(st.events, e)
end
local function new_state(meta_sp)
  return {phase = "story_select", mode = "story", ["meta-sp"] = (meta_sp or 0), t = 0, ["beat-t"] = 0, bpm = 100, beat = 0, ["chapter-idx"] = 1, ["player-stamina"] = 100, ["player-max-stamina"] = 100, ["player-energy"] = 0, ["enemy-stamina"] = 0, ["enemy-max-stamina"] = 0, combo = 0, ["combo-t"] = 0, score = 0, ["bars-left"] = 0, ["total-bars"] = 0, ["current-crew"] = nil, ["last-move"] = nil, ["last-move-t"] = 0, ["enemy-move"] = nil, ["enemy-move-t"] = 0, events = {}, ["next-id"] = 1, unlocked = {"freeze", "groove", "bounce", "lock", "hit", "pose"}, result = nil, dialog = nil, ["dialog-t"] = 0}
end
local function start_chapter(st, idx)
  local ch = chapters[idx]
  st["chapter-idx"] = idx
  st["phase"] = "story_battle"
  st["t"] = 0
  st["beat-t"] = 0
  st["beat"] = 0
  st["bpm"] = ch.bpm
  st["player-stamina"] = 100
  st["player-max-stamina"] = 100
  st["player-energy"] = 0
  st["enemy-stamina"] = ch["enemy-stamina"]
  st["enemy-max-stamina"] = ch["enemy-stamina"]
  st["combo"] = 0
  st["combo-t"] = 0
  st["score"] = 0
  st["bars-left"] = ch.bars
  st["total-bars"] = ch.bars
  st["current-crew"] = ch.crew
  st["last-move"] = nil
  st["last-move-t"] = 0
  st["enemy-move"] = nil
  st["enemy-move-t"] = 0
  st["result"] = nil
  st["dialog"] = crews[ch.crew].taunt
  st["dialog-t"] = 2.0
  return emit(st, {type = "chapter_start", chapter = idx, crew = ch.crew})
end
local function use_move(st, move_id)
  local m = moves[move_id]
  if (m and (m.cost <= st["player-energy"])) then
    st["player-energy"] = (st["player-energy"] - m.cost)
    st["enemy-stamina"] = (st["enemy-stamina"] - m.power)
    st["combo"] = (st.combo + 1)
    st["combo-t"] = 2.0
    st["last-move"] = move_id
    st["last-move-t"] = 0.5
    st["score"] = (st.score + (m.power * (1 + math.floor((st.combo / 3)))))
    if (st["enemy-stamina"] <= 0) then
      st["enemy-stamina"] = 0
      st["phase"] = "story_win"
      st["result"] = "win"
      emit(st, {type = "battle_win", chapter = st["chapter-idx"]})
    else
    end
    emit(st, {type = "player_move", move = move_id, power = m.power})
    return true
  else
    return nil
  end
end
local function enemy_attack(st)
  local crew = crews[st["current-crew"]]
  local style_key = crew.style
  local style = styles[style_key]
  local move_ids = style.moves
  local move_id = move_ids[(math.floor((math.random() * #move_ids)) + 1)]
  local m = moves[move_id]
  if m then
    st["player-stamina"] = (st["player-stamina"] - m.power)
    st["enemy-move"] = move_id
    st["enemy-move-t"] = 0.5
    if (st["player-stamina"] <= 0) then
      st["player-stamina"] = 0
      st["phase"] = "story_lose"
      st["result"] = "lose"
      emit(st, {type = "battle_lose", chapter = st["chapter-idx"]})
    else
    end
    return emit(st, {type = "enemy_move", move = move_id, power = m.power})
  else
    return nil
  end
end
local function step_story(st, dt)
  st["t"] = (st.t + dt)
  st["beat-t"] = (st["beat-t"] + dt)
  local beat_dur = (60 / st.bpm)
  if (st["beat-t"] >= beat_dur) then
    st["beat-t"] = (st["beat-t"] - beat_dur)
    st["beat"] = (st.beat + 1)
    st["player-energy"] = math.min(10, (st["player-energy"] + 1))
    if (0 == (st.beat % 4)) then
      enemy_attack(st)
    else
    end
  else
  end
  st["combo-t"] = (st["combo-t"] - dt)
  if (st["combo-t"] <= 0) then
    st["combo"] = 0
  else
  end
  st["last-move-t"] = (st["last-move-t"] - dt)
  st["enemy-move-t"] = (st["enemy-move-t"] - dt)
  if (st["dialog-t"] > 0) then
    st["dialog-t"] = (st["dialog-t"] - dt)
  else
  end
  if ((0 == (st.beat % 4)) and (st.beat > 0)) then
    st["bars-left"] = math.max(0, (st["bars-left"] - 1))
    if (st["bars-left"] <= 0) then
      if (st["player-stamina"] > st["enemy-stamina"]) then
        st["phase"] = "story_win"
        st["result"] = "win"
        emit(st, {type = "battle_win", chapter = st["chapter-idx"]})
      else
        st["phase"] = "story_lose"
        st["result"] = "lose"
        emit(st, {type = "battle_lose", chapter = st["chapter-idx"]})
      end
    else
    end
  else
  end
  return st.events
end
local function step(st, dt)
  st["events"] = {}
  if (st.phase == "story_battle") then
    return step_story(st, dt)
  else
    return st.events
  end
end
return {styles = styles, crews = crews, chapters = chapters, moves = moves, ["new-state"] = new_state, ["start-chapter"] = start_chapter, ["use-move"] = use_move, step = step}
