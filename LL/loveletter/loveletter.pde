import java.util.ArrayList;
import java.util.Collections;

// ==================== 遊戲狀態列舉 ====================
enum GameState {
  MAIN_MENU,        // 主選單（開始遊戲 / 查看目前卡片樣式）
  CARD_GALLERY,     // 卡片樣式展示室（1~8號角色與懸浮特效預覽）
  SETUP,            // 選擇人數畫面
  ROUND_START,      // 回合開始發牌
  TURN_DRAW,        // 玩家抽牌
  PLAYER_ACTION,    // 玩家選擇要打出的牌
  SELECT_TARGET,    // 玩家選擇卡牌目標
  GUARD_GUESS,      // 衛兵猜測目標手牌
  PRIEST_PEEK,      // 神父偷看對手手牌確認畫面（等待玩家點擊確認）
  AI_TURN,          // AI 思考與行動
  ROUND_END,        // 單局結算
  GAME_OVER         // 全場總冠軍結算
}

GameState currentState = GameState.MAIN_MENU;

// ==================== 全域變數 ====================
PImage bgImg;                        // 外部背景圖片 (bg/bg.jpg)
PImage[] cardArt = new PImage[9];    // 角色專屬插畫陣列 (cha/card_1.jpg ~ card_8.jpg)
PImage[] npcAvatars = new PImage[6]; // 敵對角色人像陣列 (npc/npc_1.jpg ~ npc_5.jpg)
Card[] sampleCards = new Card[9];    // 圖鑑展示用的 1~8 號範例卡牌物件

int totalPlayers = 4;
int targetTokens = 4;
ArrayList<Player> players = new ArrayList<Player>();
ArrayList<Card> deck = new ArrayList<Card>();
Card hiddenRemovedCard; // 開局蓋著移除的一張牌（王子抽空牌庫時使用）
ArrayList<Card> faceUpRemovedCards = new ArrayList<Card>(); // 2人局翻開移除的3張牌

int currentPlayerIndex = 0;
int roundStarterIndex = 0;
Card selectedCardToPlay = null;
int selectedCardSlot = -1;
Player selectedTarget = null;

// 神父偷看專用暫存變數
Player priestPeekTarget = null;
Card priestPeekCard = null;

// 底部歷史資訊欄展開狀態與捲動偏移
boolean isLogExpanded = false;
int logScrollOffset = 0;

String statusMessage = "歡迎來到《情書》！請選擇遊玩人數。";
ArrayList<String> gameLog = new ArrayList<String>();
int aiTimer = 0;
int aiThinkDuration = 1500; // 【新增】NPC 單回合思考時間（毫秒，最多 2000 毫秒 = 2 秒）

// 角色名稱與簡述
final String[] CARD_NAMES = {
  "", "1 衛兵", "2 神父", "3 男爵", "4 皇室護衛", "5 王子", "6 國王", "7 伯爵夫人", "8 公主"
};
final String[] CARD_DESCS = {
  "",
  "猜測一名對手的手牌(非衛兵)，猜中則出局",
  "偷看一名對手的手牌",
  "與一名對手比手牌數字，較小者出局",
  "直到你下個回合前，免疫所有其他玩家的效果",
  "指定一名玩家(可含自己)棄牌並重抽一張",
  "與一名對手交換手牌",
  "若你同時持有國王或王子，必須打出此牌",
  "數值最高(8)，但若你棄掉或打出此牌則直接出局"
};

// 直立撲克牌尺寸常數
final float HAND_CARD_W = 130;
final float HAND_CARD_H = 185;
final float HAND_CARD_Y = 440;
final float HAND_CARD_GAP = 40;

// ==================== 初始化設定 ====================
void setup() {
  size(1100, 750);
  textFont(createFont("Microsoft JhengHei", 16));
  
  println("請確認你的圖片是否放在這個資料夾內：" + dataPath(""));
  
  // 1. 載入並縮放背景圖片 (data/bg/bg.jpg)
  bgImg = loadImage("bg/bg.jpg");
  if (bgImg != null && bgImg.width > 0) {
    bgImg.resize(width, height);
    addLog(" 成功載入背景圖 bg/bg.jpg");
  } else {
    addLog("找不到 bg/bg.jpg（或格式不支援），使用預設絨布背景");
  }


  // 2. 載入 1 到 8 號角色專屬插畫 (data/cha/card_1.jpg ~ card_8.jpg)
  loadCardArt();

  // 3. 載入敵對角色人像圖片 (data/npc/npc_1.jpg ~ npc_5.jpg)
  loadNpcAvatars();

  // 4. 建立圖鑑展示用的 1~8 號卡牌物件
  for (int i = 1; i <= 8; i++) {
    sampleCards[i] = new Card(i);
  }
  
  addLog("系統初始化完成。");
}

void loadCardArt() {
  cardArt[1] = loadSingleImage("cha/card_1.jpg"); // 1 衛兵
  cardArt[2] = loadSingleImage("cha/card_2.jpg"); // 2 神父
  cardArt[3] = loadSingleImage("cha/card_3.jpg"); // 3 男爵
  cardArt[4] = loadSingleImage("cha/card_4.jpg"); // 4 皇室護衛
  cardArt[5] = loadSingleImage("cha/card_5.jpg"); // 5 王子
  cardArt[6] = loadSingleImage("cha/card_6.jpg"); // 6 國王
  cardArt[7] = loadSingleImage("cha/card_7.jpg"); // 7 伯爵夫人
  cardArt[8] = loadSingleImage("cha/card_8.jpg"); // 8 公主

  int loadedCount = 0;
  for (int i = 1; i <= 8; i++) {
    if (cardArt[i] != null) loadedCount++;
  }
  addLog("已成功載入 " + loadedCount + " 張角色專屬插畫。");
}

// ==================== 資訊欄角色關鍵字自動上色繪製函式 ====================
// ==================== 資訊欄角色關鍵字自動上色繪製函式 ====================
// ==================== 資訊欄角色關鍵字自動上色繪製函式 ====================
void drawColoredLogLine(String line, float startX, float y, color defaultColor) {
  // 角色關鍵字（把較長或含編號的放前面，確保優先完整比對）
  String[] keywords = {
    "1 衛兵", "2 神父", "3 男爵", "4 皇室護衛", "5 王子", "6 國王", "7 伯爵夫人", "8 公主",
    "皇室護衛", "伯爵夫人", "衛兵", "神父", "男爵", "王子", "國王", "公主"
  };
  color[] kwColors = {
    color(135, 195, 255), // 1 衛兵：鋼鐵淺藍
    color(210, 165, 255), // 2 神父：柔和薰衣草紫
    color(115, 235, 165), // 3 男爵：祖母綠
    color(80, 230, 255),  // 4 皇室護衛：冰晶青
    color(255, 180, 95),  // 5 王子：亮橘金
    color(255, 225, 85),  // 6 國王：耀眼金黃
    color(255, 145, 185), // 7 伯爵夫人：珊瑚粉紅
    color(255, 105, 140), // 8 公主：霓虹玫瑰紅

    // 不含編號時的相同配色
    color(80, 230, 255),  // 皇室護衛
    color(255, 145, 185), // 伯爵夫人
    color(135, 195, 255), // 衛兵
    color(210, 165, 255), // 神父
    color(115, 235, 165), // 男爵
    color(255, 180, 95),  // 王子
    color(255, 225, 85),  // 國王
    color(255, 105, 140)  // 公主
  };

  float curX = startX;
  int idx = 0;

  while (idx < line.length()) {
    int bestPos = -1;
    int bestKwIdx = -1;

    // 尋找接下來最早出現的角色關鍵字
    for (int k = 0; k < keywords.length; k++) {
      int pos = line.indexOf(keywords[k], idx);
      if (pos != -1) {
        if (bestPos == -1 || pos < bestPos || (pos == bestPos && keywords[k].length() > keywords[bestKwIdx].length())) {
          bestPos = pos;
          bestKwIdx = k;
        }
      }
    }

    if (bestPos == -1) {
      // 後面沒有任何關鍵字，直接用預設顏色畫完剩餘文字
      String rest = line.substring(idx);
      fill(defaultColor);
      text(rest, curX, y);
      break;
    }

    // 1. 先畫出關鍵字前面的普通文字
    if (bestPos > idx) {
      String normalPart = line.substring(idx, bestPos);
      fill(defaultColor);
      text(normalPart, curX, y);
      curX += textWidth(normalPart);
    }

    // 2. 再用專屬顏色畫出角色關鍵字
    String kw = keywords[bestKwIdx];
    fill(kwColors[bestKwIdx]);
    text(kw, curX, y);
    curX += textWidth(kw);

    // 往後推進
    idx = bestPos + kw.length();
  }
}

// ==================== 新增對戰紀錄函式 ====================
void addLog(String msg) {
  gameLog.add(msg);
  // 限制最多保留 200 筆紀錄，避免遊戲跑太久佔用過多記憶體
  if (gameLog.size() > 200) {
    gameLog.remove(0);
  }
  // 同時在底部 Console 印出一份方便除錯
  println(msg);
}
// 逐張載入敵對角色人像 (npc/npc_1.jpg ~ npc/npc_5.jpg)
void loadNpcAvatars() {
  int loadedNpcCount = 0;
  for (int i = 1; i <= 5; i++) {
    npcAvatars[i] = loadSingleImage("npc/npc_" + i + ".jpg");
    if (npcAvatars[i] != null) loadedNpcCount++;
  }
  addLog("已成功載入 " + loadedNpcCount + " 張敵對角色 (NPC) 人像圖片。");
}

PImage loadSingleImage(String filename) {
  PImage img = loadImage(filename);
  if (img != null && img.width > 0) {
    return img;
  } else {
    println("提示：未能載入 " + filename + "（將使用預設樣式）");
    return null;
  }
}

void draw() {
  drawBackground();

  if (currentState == GameState.MAIN_MENU) {
    drawMainMenuScreen();
    return;
  }
  if (currentState == GameState.CARD_GALLERY) {
    drawCardGalleryScreen();
    return;
  }
  if (currentState == GameState.SETUP) {
    drawSetupScreen();
    return;
  }

  // 繪製主對戰遊戲畫面
  drawTopInfo();
  drawDeckAndRemovedArea();
  drawPlayersArea();
  drawCenterBanner(); // 【新增】畫面正中間固定長條資訊欄（顯示最新兩行行動結果）
  drawLogArea();      // 底部可展開／收合的歷史資訊欄

  // 若處於「神父偷看確認畫面」，在最上層繪製專屬確認彈窗
  if (currentState == GameState.PRIEST_PEEK) {
    drawPriestPeekOverlay();
  }

  // 處理自動狀態切換
  handleAutomatedStates();
}

// ==================== 狀態自動推進邏輯 ====================
void handleAutomatedStates() {
  if (currentState == GameState.ROUND_START) {
    startNewRound();
  } 
  else if (currentState == GameState.TURN_DRAW) {
    Player p = players.get(currentPlayerIndex);
    if (p.isEliminated) {
      nextTurn();
      return;
    }
    p.isProtected = false; 

    if (deck.isEmpty()) {
      endRound();
      return;
    }

    Card drawn = deck.remove(0);
    p.hand.add(drawn);
    addLog(p.name + " 抽了一張牌。");

    if (p.isHuman) {
      if (mustPlayCountess(p)) {
        statusMessage = "【強制規則】你同時持有伯爵夫人與國王/王子，必須打出伯爵夫人！";
      } else {
        statusMessage = "輪到你了！請點擊下方你想打出的手牌。";
      }
      currentState = GameState.PLAYER_ACTION;
    } else {
      statusMessage = p.name + " 正在思考...";
      aiTimer = millis();
      // 【修改】設定 NPC 思考時間為 0.8 ~ 2.0 秒之間（最多 2 秒）
      aiThinkDuration = (int)random(800, 2001);
      currentState = GameState.AI_TURN;
    }
  } 
  else if (currentState == GameState.AI_TURN) {
    if (millis() - aiTimer >= aiThinkDuration) {
      executeAITurn(players.get(currentPlayerIndex));
    }
  }
}

// ==================== 遊戲流程控制 ====================
void initGame(int numPlayers) {
  totalPlayers = numPlayers;
  if (totalPlayers == 2) targetTokens = 6;
  else if (totalPlayers == 3) targetTokens = 5;
  else if (totalPlayers == 4) targetTokens = 4;
  else targetTokens = 3;

  players.clear();
  players.add(new Player("你 (玩家1)", true, 0));
  for (int i = 1; i < totalPlayers; i++) {
    players.add(new Player("貴族 " + i, false, i));
  }

  roundStarterIndex = 0;
  isLogExpanded = false;
  logScrollOffset = 0;
  gameLog.clear();
  addLog("遊戲開始！共 " + totalPlayers + " 人遊玩，先獲得 " + targetTokens + " 枚好感指示物者獲勝！");
  currentState = GameState.ROUND_START;
}

void startNewRound() {
  deck.clear();
  faceUpRemovedCards.clear();

  int deckMultiplier = (totalPlayers <= 4) ? 1 : 2;
  for (int m = 0; m < deckMultiplier; m++) {
    for (int i = 0; i < 5; i++) deck.add(new Card(1));
    for (int i = 0; i < 2; i++) deck.add(new Card(2));
    for (int i = 0; i < 2; i++) deck.add(new Card(3));
    for (int i = 0; i < 2; i++) deck.add(new Card(4));
    for (int i = 0; i < 2; i++) deck.add(new Card(5));
    deck.add(new Card(6));
    deck.add(new Card(7));
    deck.add(new Card(8));
  }

  Collections.shuffle(deck);
  hiddenRemovedCard = deck.remove(0);

  if (totalPlayers == 2) {
    for (int i = 0; i < 3; i++) {
      faceUpRemovedCards.add(deck.remove(0));
    }
  }

  for (Player p : players) {
    p.resetForRound();
    p.hand.add(deck.remove(0));
  }

  currentPlayerIndex = roundStarterIndex;
  addLog("--- 新的一局開始！由 " + players.get(currentPlayerIndex).name + " 先攻 ---");
  currentState = GameState.TURN_DRAW;
}

void nextTurn() {
  int aliveCount = 0;
  for (Player p : players) {
    if (!p.isEliminated) aliveCount++;
  }
  if (aliveCount <= 1 || deck.isEmpty()) {
    endRound();
    return;
  }

  do {
    currentPlayerIndex = (currentPlayerIndex + 1) % totalPlayers;
  } while (players.get(currentPlayerIndex).isEliminated);

  currentState = GameState.TURN_DRAW;
}

void endRound() {
  addLog("=== 本局結束，開始結算！ ===");
  ArrayList<Player> survivors = new ArrayList<Player>();
  for (Player p : players) {
    if (!p.isEliminated) {
      survivors.add(p);
      addLog(p.name + " 存活，手牌為：" + p.hand.get(0).name + " (棄牌總和: " + p.getDiscardSum() + ")");
    }
  }

  Player winner = survivors.get(0);
  for (int i = 1; i < survivors.size(); i++) {
    Player challenger = survivors.get(i);
    int wVal = winner.hand.get(0).value;
    int cVal = challenger.hand.get(0).value;
    if (cVal > wVal || (cVal == wVal && challenger.getDiscardSum() > winner.getDiscardSum())) {
      winner = challenger;
    }
  }

  winner.tokens++;
  roundStarterIndex = players.indexOf(winner);
  statusMessage = "本局勝者是【" + winner.name + "】！獲得 1 枚好感指示物。點擊畫面繼續。";
  addLog("★ " + winner.name + " 贏得本局，獲得 1 枚好感指示物！(目前 " + winner.tokens + "/" + targetTokens + ")");

  if (winner.tokens >= targetTokens) {
    statusMessage = "🎉 恭喜【" + winner.name + "】集滿 " + targetTokens + " 枚好感指示物，贏得最終勝利！";
    currentState = GameState.GAME_OVER;
  } else {
    currentState = GameState.ROUND_END;
  }
}

// ==================== 卡牌效果與規則執行 ====================
boolean mustPlayCountess(Player p) {
  boolean hasCountess = false;
  boolean hasKingOrPrince = false;
  for (Card c : p.hand) {
    if (c.value == 7) hasCountess = true;
    if (c.value == 5 || c.value == 6) hasKingOrPrince = true;
  }
  return hasCountess && hasKingOrPrince;
}

ArrayList<Player> getValidTargets(Player actor, boolean canTargetSelf) {
  ArrayList<Player> targets = new ArrayList<Player>();
  for (Player p : players) {
    if (!p.isEliminated && !p.isProtected) {
      if (p == actor && !canTargetSelf) continue;
      targets.add(p);
    }
  }
  return targets;
}

void resolveCardEffect(Player actor, Card card, Player target, int guardGuessValue) {
  actor.hand.remove(card);
  actor.discardPile.add(card);
  addLog(actor.name + " 打出了【" + card.name + "】");

  if (card.value == 8) {
    eliminatePlayer(actor, "棄掉了公主");
    nextTurn();
    return;
  }

  if (card.value == 4) {
    actor.isProtected = true;
    addLog(actor.name + " 獲得皇室護衛保護，直到下回合前免疫效果。");
    nextTurn();
    return;
  }

  if (card.value == 7) {
    nextTurn();
    return;
  }

  if (target == null) {
    addLog("場上沒有可指定的有效目標，卡牌效果無效。");
    nextTurn();
    return;
  }

  switch (card.value) {
    case 1:
      addLog(actor.name + " 猜測 " + target.name + " 的手牌是【" + CARD_NAMES[guardGuessValue] + "】");
      if (target.hand.get(0).value == guardGuessValue) {
        eliminatePlayer(target, "被衛兵猜中手牌");
      } else {
        addLog("猜錯了！" + target.name + " 安全過關。");
      }
      break;

    case 2:
      addLog(actor.name + " 偷看了 " + target.name + " 的手牌。");
      if (actor.isHuman) {
        // 人類玩家使用神父時，暫停流程並開啟專屬看牌視窗，等待玩家點擊確認
        priestPeekTarget = target;
        priestPeekCard = target.hand.get(0);
        addLog("（秘報）你偷看到 " + target.name + " 的手牌是【" + priestPeekCard.name + "】");
        statusMessage = "【神父能力】已窺探到 " + target.name + " 的手牌，請確認後繼續！";
        currentState = GameState.PRIEST_PEEK;
        return; // 直接 return，直到玩家點擊確認按鈕才呼叫 nextTurn()
      }
      break;

    case 3:
      int actorVal = actor.hand.get(0).value;
      int targetVal = target.hand.get(0).value;
      addLog(actor.name + " 與 " + target.name + " 進行手牌比大小！");
      if (actorVal > targetVal) {
        eliminatePlayer(target, "比大小輸給了 " + actor.name + " (" + target.hand.get(0).name + " < " + actor.hand.get(0).name + ")");
      } else if (targetVal > actorVal) {
        eliminatePlayer(actor, "比大小輸給了 " + target.name + " (" + actor.hand.get(0).name + " < " + target.hand.get(0).name + ")");
      } else {
        addLog("雙方手牌數字相同，平手無事！");
      }
      break;

    case 5:
      Card discarded = target.hand.remove(0);
      target.discardPile.add(discarded);
      addLog(target.name + " 棄掉了【" + discarded.name + "】");
      if (discarded.value == 8) {
        eliminatePlayer(target, "被迫棄掉了公主");
      } else {
        Card newCard = deck.isEmpty() ? hiddenRemovedCard : deck.remove(0);
        target.hand.add(newCard);
        addLog(target.name + " 重新抽了一張牌。");
      }
      break;

    case 6:
      Card actorCard = actor.hand.remove(0);
      Card targetCard = target.hand.remove(0);
      actor.hand.add(targetCard);
      target.hand.add(actorCard);
      addLog(actor.name + " 與 " + target.name + " 交換了手牌！");
      break;
  }

  nextTurn();
}

void eliminatePlayer(Player p, String reason) {
  p.isEliminated = true;
  while (!p.hand.isEmpty()) {
    p.discardPile.add(p.hand.remove(0));
  }
  addLog("💀 " + p.name + " 出局了！（原因：" + reason + "）");
}

// ==================== 簡易 AI 決策邏輯 ====================
void executeAITurn(Player ai) {
  Card c0 = ai.hand.get(0);
  Card c1 = ai.hand.get(1);
  Card cardToPlay;

  if (mustPlayCountess(ai)) {
    cardToPlay = (c0.value == 7) ? c0 : c1;
  } 
  else if (c0.value == 8) cardToPlay = c1;
  else if (c1.value == 8) cardToPlay = c0;
  else {
    cardToPlay = (c0.value <= c1.value) ? c0 : c1;
  }

  boolean canTargetSelf = (cardToPlay.value == 5);
  ArrayList<Player> validTargets = getValidTargets(ai, canTargetSelf);
  Player target = null;

  if (!validTargets.isEmpty()) {
    if (cardToPlay.value == 5 && validTargets.size() > 1) {
      validTargets.remove(ai);
    }
    target = validTargets.get((int)random(validTargets.size()));
  }

  int guess = (int)random(2, 9);
  resolveCardEffect(ai, cardToPlay, target, guess);
}

// ==================== 滑鼠滾輪事件（控制展開後的歷史紀錄捲動） ====================
void mouseWheel(MouseEvent event) {
  if (isLogExpanded && currentState != GameState.MAIN_MENU && currentState != GameState.CARD_GALLERY && currentState != GameState.SETUP) {
    float e = event.getCount();
    int maxVisibleLines = 18;
    int maxScroll = max(0, gameLog.size() - maxVisibleLines);
    logScrollOffset = constrain(logScrollOffset - (int)e, 0, maxScroll);
  }
}

// ==================== 滑鼠點擊互動 ====================
void mousePressed() {
  // 0. 主選單畫面（開始遊戲 / 查看目前卡片樣式）
  if (currentState == GameState.MAIN_MENU) {
    float btnW = 280;
    float btnH = 68;
    float btnX = width/2 - btnW/2;

    if (mouseX > btnX && mouseX < btnX + btnW && mouseY > 340 && mouseY < 340 + btnH) {
      currentState = GameState.SETUP;
      return;
    }
    if (mouseX > btnX && mouseX < btnX + btnW && mouseY > 435 && mouseY < 435 + btnH) {
      currentState = GameState.CARD_GALLERY;
      return;
    }
    return;
  }

  // 0.5 卡片樣式展示室：點擊「返回主選單」按鈕
  if (currentState == GameState.CARD_GALLERY) {
    if (mouseX > 30 && mouseX < 180 && mouseY > 25 && mouseY < 68) {
      currentState = GameState.MAIN_MENU;
    }
    return;
  }

  // 1. 選擇人數畫面
  if (currentState == GameState.SETUP) {
    if (mouseX > 30 && mouseX < 180 && mouseY > 25 && mouseY < 68) {
      currentState = GameState.MAIN_MENU;
      return;
    }

    for (int n = 2; n <= 6; n++) {
      float bx = 230 + (n - 2) * 135;
      float by = 380;
      if (mouseX > bx && mouseX < bx + 110 && mouseY > by && mouseY < by + 60) {
        initGame(n);
      }
    }
    return;
  }

  // ==================== 優先攔截：底部歷史紀錄展開/收合按鈕 ====================
  float logTopY = isLogExpanded ? 290 : 640;
  float toggleBtnW = 165;
  float toggleBtnH = 30;
  float toggleBtnX = width - toggleBtnW - 20;
  float toggleBtnY = logTopY + 8;

  if (mouseX > toggleBtnX && mouseX < toggleBtnX + toggleBtnW && mouseY > toggleBtnY && mouseY < toggleBtnY + toggleBtnH) {
    isLogExpanded = !isLogExpanded;
    if (isLogExpanded) {
      logScrollOffset = 0; // 展開時預設顯示最新的一頁紀錄
    }
    return;
  }

  // 若資訊欄正處於展開狀態，點擊資訊欄內部不誤觸背後的遊戲按鈕
  if (isLogExpanded && mouseY > logTopY) {
    return;
  }

  // ==================== 神父偷看對手手牌確認按鈕 ====================
  if (currentState == GameState.PRIEST_PEEK) {
    float btnW = 240;
    float btnH = 52;
    float btnX = width/2 - btnW/2;
    float btnY = 545;
    if (mouseX > btnX && mouseX < btnX + btnW && mouseY > btnY && mouseY < btnY + btnH) {
      priestPeekTarget = null;
      priestPeekCard = null;
      nextTurn(); // 玩家確認後，才正式推進到下一個人的回合
    }
    return;
  }

  // 2. 單局結算點擊繼續
  if (currentState == GameState.ROUND_END) {
    currentState = GameState.ROUND_START;
    return;
  }

  // 3. 全場結束點擊回到主選單
  if (currentState == GameState.GAME_OVER) {
    currentState = GameState.MAIN_MENU;
    return;
  }

  Player human = players.get(0);

  // 4. 玩家選擇要打出的手牌
  if (currentState == GameState.PLAYER_ACTION) {
    int handCount = human.hand.size();
    float totalHandW = handCount * HAND_CARD_W + (handCount - 1) * HAND_CARD_GAP;
    float startHandX = (width - totalHandW) / 2.0;

    for (int i = 0; i < handCount; i++) {
      float cx = startHandX + i * (HAND_CARD_W + HAND_CARD_GAP);
      float cy = HAND_CARD_Y;
      if (mouseX > cx && mouseX < cx + HAND_CARD_W && mouseY > cy && mouseY < cy + HAND_CARD_H) {
        Card chosen = human.hand.get(i);
        if (mustPlayCountess(human) && chosen.value != 7) {
          statusMessage = "⚠️ 違反規則！你必須打出【7 伯爵夫人】！";
          return;
        }
        selectedCardToPlay = chosen;
        selectedCardSlot = i;

        if (chosen.value == 4 || chosen.value == 7 || chosen.value == 8) {
          resolveCardEffect(human, chosen, null, 0);
        } else {
          boolean canSelf = (chosen.value == 5);
          ArrayList<Player> targets = getValidTargets(human, canSelf);
          if (targets.isEmpty()) {
            resolveCardEffect(human, chosen, null, 0);
          } else {
            statusMessage = "請點擊上方一位【高亮顯示】的玩家作為目標：";
            currentState = GameState.SELECT_TARGET;
          }
        }
      }
    }
  }
  // 5. 玩家選擇目標玩家（對齊 NPC 卡片尺寸 185 x 205）
  else if (currentState == GameState.SELECT_TARGET) {
    boolean canSelf = (selectedCardToPlay.value == 5);
    ArrayList<Player> validTargets = getValidTargets(human, canSelf);

    // 檢查是否點擊自己 (王子)
    if (canSelf && mouseX > 200 && mouseX < 900 && mouseY > 370 && mouseY < 632) {
      resolveCardEffect(human, selectedCardToPlay, human, 0);
      return;
    }

    int aiCount = totalPlayers - 1;
    float cardW = 185;
    float cardH = 205;
    float spacing = 20;
    float startX = (width - (aiCount * cardW + (aiCount - 1) * spacing)) / 2.0;

    for (int i = 1; i < totalPlayers; i++) {
      Player p = players.get(i);
      float px = startX + (i - 1) * (cardW + spacing);
      float py = 95;
      if (mouseX > px && mouseX < px + cardW && mouseY > py && mouseY < py + cardH) {
        if (validTargets.contains(p)) {
          selectedTarget = p;
          if (selectedCardToPlay.value == 1) {
            statusMessage = "請選擇你要猜測 " + p.name + " 持有的角色號碼 (2~8)：";
            currentState = GameState.GUARD_GUESS;
          } else {
            resolveCardEffect(human, selectedCardToPlay, p, 0);
          }
        } else {
          statusMessage = "⚠️ 該玩家已出局或受皇室護衛保護，請選擇其他目標！";
        }
      }
    }
  }
  // 6. 衛兵猜牌按鈕點擊
  else if (currentState == GameState.GUARD_GUESS) {
    for (int v = 2; v <= 8; v++) {
      float bx = 175 + (v - 2) * 110;
      float by = 385;
      if (mouseX > bx && mouseX < bx + 95 && mouseY > by && mouseY < by + 50) {
        resolveCardEffect(human, selectedCardToPlay, selectedTarget, v);
      }
    }
  }
}

// ==================== 畫面繪製函式 ====================
void drawBackground() {
  if (bgImg != null && bgImg.width > 0) {
    image(bgImg, 0, 0);
    fill(0, 0, 0, 80);
    noStroke();
    rect(0, 0, width, height);
  } else {
    noStroke();
    for (int r = max(width, height); r > 0; r -= 25) {
      float ratio = map(r, 0, max(width, height), 0, 1);
      fill(lerpColor(color(115, 25, 40), color(35, 10, 18), ratio));
      ellipse(width/2, height/2, r * 1.4, r);
    }
  }

  if (currentState != GameState.MAIN_MENU && currentState != GameState.CARD_GALLERY && currentState != GameState.SETUP) {
    noFill();
    stroke(212, 175, 55, 110);
    strokeWeight(2);
    rect(15, 65, width - 30, height - 210, 16);
  }
}

void drawBackButton() {
  boolean hover = (mouseX > 30 && mouseX < 180 && mouseY > 25 && mouseY < 68);
  fill(hover ? color(212, 175, 55) : color(55, 35, 30, 220));
  stroke(212, 175, 55);
  strokeWeight(1.5);
  rect(30, 25, 150, 43, 8);

  fill(hover ? color(40, 20, 10) : color(255, 240, 200));
  textAlign(CENTER, CENTER);
  textSize(16);
  text("← 返回主選單", 105, 46);
}

void drawMainMenuScreen() {
  fill(35, 18, 18, 210);
  stroke(212, 175, 55);
  strokeWeight(2.5);
  rect(width/2 - 330, 120, 660, 470, 20);

  fill(255, 225, 140);
  textAlign(CENTER, CENTER);
  textSize(46);
  text("《情書 Love Letter》", width/2, 195);

  fill(220, 205, 185);
  textSize(18);
  text("宮廷推理與心機對決模擬器", width/2, 255);

  stroke(212, 175, 55, 140);
  strokeWeight(1.5);
  line(width/2 - 180, 290, width/2 + 180, 290);

  float btnW = 280;
  float btnH = 68;
  float btnX = width/2 - btnW/2;

  boolean hoverStart = (mouseX > btnX && mouseX < btnX + btnW && mouseY > 340 && mouseY < 340 + btnH);
  fill(hoverStart ? color(235, 185, 40) : color(145, 35, 55));
  stroke(hoverStart ? color(255, 245, 180) : color(212, 175, 55));
  strokeWeight(hoverStart ? 3 : 2);
  rect(btnX, 340, btnW, btnH, 12);

  fill(hoverStart ? color(40, 15, 10) : color(255, 245, 225));
  textSize(24);
  text("開始遊戲", width/2, 340 + btnH/2);

  boolean hoverGallery = (mouseX > btnX && mouseX < btnX + btnW && mouseY > 435 && mouseY < 435 + btnH);
  fill(hoverGallery ? color(212, 175, 55) : color(55, 38, 32));
  stroke(hoverGallery ? color(255, 245, 180) : color(180, 150, 90));
  strokeWeight(hoverGallery ? 3 : 2);
  rect(btnX, 435, btnW, btnH, 12);

  fill(hoverGallery ? color(40, 20, 10) : color(245, 235, 210));
  textSize(22);
  text("查看目前卡片樣式", width/2, 435 + btnH/2);
}

void drawCardGalleryScreen() {
  drawBackButton();

  fill(255, 230, 160);
  textAlign(CENTER, CENTER);
  textSize(32);
  text("角色卡片樣式圖鑑 (1 ~ 8 號)", width/2, 45);

  fill(210, 195, 175);
  textSize(15);
  text("將滑鼠游標移至卡片上方，可即時預覽「懸浮浮起」與「外框提亮發光」效果", width/2, 85);

  int cols = 4;
  float gapX = 65;
  float gapY = 45;
  float totalGridW = cols * HAND_CARD_W + (cols - 1) * gapX;
  float startX = (width - totalGridW) / 2.0;
  float startY = 130;

  Card hoveredCard = null;

  for (int idx = 1; idx <= 8; idx++) {
    int col = (idx - 1) % cols;
    int row = (idx - 1) / cols;
    float cx = startX + col * (HAND_CARD_W + gapX);
    float cy = startY + row * (HAND_CARD_H + gapY);

    boolean isHover = (mouseX > cx && mouseX < cx + HAND_CARD_W && mouseY > cy && mouseY < cy + HAND_CARD_H);
    if (isHover) {
      hoveredCard = sampleCards[idx];
    }

    drawSingleCardVisual(sampleCards[idx], cx, cy, HAND_CARD_W, HAND_CARD_H, isHover);
  }

  fill(25, 15, 15, 225);
  stroke(212, 175, 55, 150);
  strokeWeight(1.5);
  rect(150, 615, width - 300, 95, 12);

  textAlign(CENTER, CENTER);
  if (hoveredCard != null) {
    String borderType = "亮銅色金屬框";
    if (hoveredCard.value >= 4 && hoveredCard.value <= 5) borderType = "銀色金屬框";
    else if (hoveredCard.value >= 6 && hoveredCard.value <= 7) borderType = "金黃色金屬框";
    else if (hoveredCard.value == 8) borderType = "動態霓虹漸層光框";

    String artStatus = (cardArt[hoveredCard.value] != null) ? "專屬插畫 (cha/card_" + hoveredCard.value + ".jpg)" : "預設羊皮紙樣式";

    fill(255, 215, 100);
    textSize(20);
    text("【" + hoveredCard.name + "】 —  外框樣式：" + borderType + "  |  卡面：" + artStatus, width/2, 643);

    fill(240);
    textSize(16);
    text("技能效果：" + hoveredCard.desc, width/2, 680);
  } else {
    fill(200, 185, 165);
    textSize(17);
    text("提示：將滑鼠停留在任一張卡片上，即可查看該角色的完整效果與外框材質說明", width/2, 662);
  }
}

void drawSetupScreen() {
  drawBackButton();

  fill(255, 240, 200);
  textAlign(CENTER, CENTER);
  textSize(42);
  text("選擇遊玩人數模式", width/2, 180);

  textSize(20);
  fill(230);
  text("請選擇遊玩總人數（包含你自己，2～4人為標準16張牌，5～6人為擴充32張牌）", width/2, 260);

  for (int n = 2; n <= 6; n++) {
    float bx = 230 + (n - 2) * 135;
    float by = 380;
    boolean hover = (mouseX > bx && mouseX < bx + 110 && mouseY > by && mouseY < by + 60);
    fill(hover ? color(212, 175, 55) : color(55, 35, 30, 220));
    stroke(212, 175, 55);
    strokeWeight(2);
    rect(bx, by, 110, 60, 10);

    fill(hover ? color(40, 20, 10) : color(255));
    textSize(22);
    text(n + " 人局", bx + 55, by + 30);
  }
}

void drawTopInfo() {
  fill(25, 15, 15, 220);
  noStroke();
  rect(0, 0, width, 55);

  fill(255, 215, 100);
  textAlign(LEFT, CENTER);
  textSize(18);
  text("目標好感：" + targetTokens + " 枚  |  剩餘牌庫：" + deck.size() + " 張", 20, 27);

  fill(255);
  textAlign(RIGHT, CENTER);
  text(statusMessage, width - 20, 27);
}

void drawDeckAndRemovedArea() {
  if (totalPlayers == 2 && !faceUpRemovedCards.isEmpty()) {
    fill(245, 238, 220);
    textAlign(LEFT, CENTER);
    textSize(14);
    String removedStr = "本局翻開移除牌：";
    for (Card c : faceUpRemovedCards) removedStr += "[" + c.name + "] ";
    text(removedStr, 25, 82);
  }
}

void drawPlayersArea() {
  // ==================== 繪製上方敵對角色 (NPC) 區塊與人像框 ====================
  int aiCount = totalPlayers - 1;
  float cardW = 185;
  float cardH = 205;
  float spacing = 20;
  float startX = (width - (aiCount * cardW + (aiCount - 1) * spacing)) / 2.0;

  for (int i = 1; i < totalPlayers; i++) {
    Player p = players.get(i);
    float px = startX + (i - 1) * (cardW + spacing);
    float py = 95;

    boolean isSelectable = false;
    if (currentState == GameState.SELECT_TARGET) {
      isSelectable = getValidTargets(players.get(0), false).contains(p);
    }

    // 1. 敵對角色外框背板
    strokeWeight(isSelectable ? 3.5 : 1.5);
    stroke(isSelectable ? color(0, 255, 170) : color(180, 150, 90));
    fill(p.isEliminated ? color(30, 22, 22, 210) : color(50, 32, 28, 230));
    rect(px, py, cardW, cardH, 12);

    // 2. 敵對角色人像框 (74 x 74 正方形雙層金框，適合放頭像照片)
    float portraitSize = 74;
    float portraitX = px + (cardW - portraitSize) / 2.0;
    float portraitY = py + 12;
    drawNpcPortraitFrame(p, portraitX, portraitY, portraitSize, isSelectable);

    // 3. NPC 名稱與好感愛心數
    fill(p.isEliminated ? 130 : color(255, 245, 225));
    textAlign(CENTER, TOP);
    textSize(16);
    text(p.name + "  ❤️" + p.tokens, px + cardW/2, portraitY + portraitSize + 8);

    // 4. 狀態標籤（出局 / 護衛保護中 / 行動中）
    textSize(13.5);
    float statusY = portraitY + portraitSize + 30;
    if (p.isEliminated) {
      fill(233, 69, 96);
      text("【已出局】", px + cardW/2, statusY);
    } else if (p.isProtected) {
      fill(100, 220, 255);
      text("🛡️ 皇室護衛保護中", px + cardW/2, statusY);
    } else if (currentPlayerIndex == i) {
      fill(255, 215, 0);
      text("▶ 思考行動中...", px + cardW/2, statusY);
    } else {
      fill(190, 175, 155);
      text("等待回合", px + cardW/2, statusY);
    }

    // 5. 棄牌堆紀錄
    fill(210, 195, 175);
    textSize(12.5);
    text("棄牌(" + p.getDiscardSum() + "): " + p.getDiscardString(), px + 10, statusY + 24, cardW - 20, 50);
  }

  // 繪製下方人類玩家區塊
  Player human = players.get(0);
  fill(45, 28, 24, 220);
  stroke(human.isProtected ? color(100, 220, 255) : color(180, 150, 90));
  strokeWeight(2);
  rect(200, 370, 700, 262, 12);

  fill(255, 245, 225);
  textAlign(LEFT, TOP);
  textSize(17);
  String humanStatus = human.name + "  ❤️ 好感指示物：" + human.tokens + " / " + targetTokens;
  if (human.isProtected) humanStatus += "  [🛡️ 皇室護衛保護中]";
  if (human.isEliminated) humanStatus += "  [💀 本局已出局]";
  text(humanStatus, 220, 380);

  textSize(14);
  fill(210, 195, 175);
  text("你的棄牌堆(總和 " + human.getDiscardSum() + ")：" + human.getDiscardString(), 220, 407);

  // 繪製人類玩家手牌（呼叫共用單張卡片繪製函式）
  int handCount = human.hand.size();
  float totalHandW = handCount * HAND_CARD_W + (handCount - 1) * HAND_CARD_GAP;
  float startHandX = (width - totalHandW) / 2.0;

  for (int i = 0; i < handCount; i++) {
    Card c = human.hand.get(i);
    float cx = startHandX + i * (HAND_CARD_W + HAND_CARD_GAP);
    float cy = HAND_CARD_Y;
    boolean hover = (currentState == GameState.PLAYER_ACTION && !isLogExpanded && mouseX > cx && mouseX < cx + HAND_CARD_W && mouseY > cy && mouseY < cy + HAND_CARD_H);

    drawSingleCardVisual(c, cx, cy, HAND_CARD_W, HAND_CARD_H, hover);
  }

  // 衛兵猜測面板（置於中央資訊欄正下方，避免重疊）
  if (currentState == GameState.GUARD_GUESS) {
    fill(30, 18, 18, 245);
    stroke(255, 215, 0);
    strokeWeight(2);
    rect(150, 368, 800, 85, 12);
    for (int v = 2; v <= 8; v++) {
      float bx = 175 + (v - 2) * 110;
      float by = 385;
      fill(75, 48, 40);
      stroke(212, 175, 55);
      rect(bx, by, 95, 50, 8);
      fill(255, 245, 225);
      textAlign(CENTER, CENTER);
      textSize(14);
      text(CARD_NAMES[v], bx + 47, by + 25);
    }
  }
}

// ==================== 【新增】畫面正中間固定長條資訊欄 ====================
// ==================== 畫面正中間固定長條資訊欄（支援角色文字變色） ====================
void drawCenterBanner() {
  float bannerW = 840;
  float bannerH = 54;
  float bannerX = width / 2.0 - bannerW / 2.0;
  float bannerY = 308;

  // 外框陰影
  noStroke();
  fill(0, 0, 0, 110);
  rect(bannerX + 3, bannerY + 4, bannerW, bannerH, 10);

  // 宮廷深色橫幅底板與雙層金框
  fill(26, 15, 15, 238);
  stroke(212, 175, 55, 210);
  strokeWeight(1.8);
  rect(bannerX, bannerY, bannerW, bannerH, 10);

  noFill();
  stroke(255, 235, 160, 70);
  strokeWeight(1);
  rect(bannerX + 3, bannerY + 3, bannerW - 6, bannerH - 6, 8);

  // 左側「最新戰況」裝飾徽章
  fill(145, 35, 55);
  stroke(212, 175, 55, 180);
  strokeWeight(1);
  rect(bannerX + 12, bannerY + 11, 82, 32, 6);

  fill(255, 235, 180);
  textAlign(CENTER, CENTER);
  textSize(13.5);
  text("最新戰況", bannerX + 53, bannerY + 27);

  // 取得 gameLog 最新兩行並顯示在橫幅內
  int totalLogs = gameLog.size();
  String prevLine = (totalLogs >= 2) ? gameLog.get(totalLogs - 2) : "";
  String latestLine = (totalLogs >= 1) ? gameLog.get(totalLogs - 1) : "等待玩家行動...";

  textAlign(LEFT, CENTER);
  float textStartX = bannerX + 108;

  if (totalLogs >= 2) {
    // 第一行：倒數第二則行動
    textSize(13);
    drawColoredLogLine("• " + prevLine, textStartX, bannerY + 17, color(205, 190, 165));

    // 第二行：最新一則執行結果
    textSize(14.5);
    drawColoredLogLine("▶ " + latestLine, textStartX, bannerY + 38, color(255, 220, 100));
  } else {
    textSize(15);
    drawColoredLogLine("▶ " + latestLine, textStartX, bannerY + 27, color(255, 220, 100));
  }
}

// ==================== 神父能力專屬確認彈窗（顯示對手頭像與手牌圖片） ====================
void drawPriestPeekOverlay() {
  if (priestPeekTarget == null || priestPeekCard == null) return;

  fill(0, 0, 0, 175);
  noStroke();
  rect(0, 0, width, height);

  float boxW = 460;
  float boxH = 480;
  float boxX = width/2 - boxW/2;
  float boxY = 140;

  fill(38, 22, 20, 248);
  stroke(212, 175, 55);
  strokeWeight(3);
  rect(boxX, boxY, boxW, boxH, 18);

  fill(255, 220, 110);
  textAlign(CENTER, CENTER);
  textSize(24);
  text("👁️ 神父的秘密窺探", width/2, boxY + 34);

  float miniAvatarSize = 46;
  float infoCenterX = width/2;
  drawNpcPortraitFrame(priestPeekTarget, infoCenterX - 95, boxY + 58, miniAvatarSize, false);

  fill(245, 235, 215);
  textAlign(LEFT, CENTER);
  textSize(18);
  text(priestPeekTarget.name + " 的手牌是：", infoCenterX - 38, boxY + 81);

  float peekCardW = 165;
  float peekCardH = 235;
  float peekCardX = width/2 - peekCardW/2;
  float peekCardY = boxY + 125;
  boolean cardHover = (mouseX > peekCardX && mouseX < peekCardX + peekCardW && mouseY > peekCardY && mouseY < peekCardY + peekCardH);

  drawSingleCardVisual(priestPeekCard, peekCardX, peekCardY, peekCardW, peekCardH, cardHover);

  float btnW = 240;
  float btnH = 52;
  float btnX = width/2 - btnW/2;
  float btnY = 545;
  boolean btnHover = (mouseX > btnX && mouseX < btnX + btnW && mouseY > btnY && mouseY < btnY + btnH);

  fill(btnHover ? color(235, 185, 40) : color(145, 35, 55));
  stroke(btnHover ? color(255, 245, 180) : color(212, 175, 55));
  strokeWeight(btnHover ? 3 : 2);
  rect(btnX, btnY, btnW, btnH, 12);

  fill(btnHover ? color(40, 15, 10) : color(255, 245, 225));
  textAlign(CENTER, CENTER);
  textSize(19);
  text("我已確認，繼續遊戲", width/2, btnY + btnH/2);
}

// ==================== 敵對角色 (NPC) 專屬人像框繪製函式 ====================
void drawNpcPortraitFrame(Player npc, float x, float y, float size, boolean isSelectable) {
  float cornerR = 12;

  noStroke();
  fill(35, 16, 20);
  rect(x, y, size, size, cornerR);

  PImage avatar = (npc.npcId >= 1 && npc.npcId <= 5) ? npcAvatars[npc.npcId] : null;
  if (avatar != null) {
    image(avatar, x + 2, y + 2, size - 4, size - 4);
  } else {
    color[] cloakColors = {
      color(0),
      color(75, 105, 145),   // 電腦 1：深海藍
      color(145, 65, 85),    // 電腦 2：酒紅玫瑰
      color(65, 125, 95),    // 電腦 3：祖母綠
      color(120, 80, 150),   // 電腦 4：紫羅蘭
      color(165, 105, 50)    // 電腦 5：琥珀金
    };
    color cloak = (npc.npcId >= 1 && npc.npcId <= 5) ? cloakColors[npc.npcId] : color(100);

    fill(cloak);
    noStroke();
    arc(x + size/2, y + size - 3, size * 0.72, size * 0.56, PI, TWO_PI);
    fill(235, 215, 190);
    ellipse(x + size/2, y + size * 0.42, size * 0.34, size * 0.38);

    fill(255, 255, 255, 150);
    textAlign(CENTER, CENTER);
    textSize(10);
    text("NPC " + npc.npcId, x + size/2, y + size - 11);
  }

  if (npc.isEliminated) {
    fill(0, 0, 0, 155);
    noStroke();
    rect(x, y, size, size, cornerR);

    stroke(233, 69, 96, 200);
    strokeWeight(3);
    line(x + 18, y + 18, x + size - 18, y + size - 18);
    line(x + size - 18, y + 18, x + 18, y + size - 18);
  }

  color outerFrame = color(212, 175, 55);
  color innerFrame = color(255, 235, 160);
  float frameWeight = 2.5;

  if (npc.isEliminated) {
    outerFrame = color(95, 80, 75);
    innerFrame = color(120, 105, 100);
  } else if (isSelectable) {
    outerFrame = color(0, 255, 170);
    innerFrame = color(200, 255, 235);
    frameWeight = 3.5;
  } else if (npc.isProtected) {
    outerFrame = color(100, 220, 255);
    innerFrame = color(215, 245, 255);
    frameWeight = 3.0;
  } else if (players.indexOf(npc) == currentPlayerIndex) {
    outerFrame = color(255, 215, 0);
    innerFrame = color(255, 255, 220);
    frameWeight = 3.5;
  }

  noFill();
  stroke(outerFrame);
  strokeWeight(frameWeight);
  rect(x, y, size, size, cornerR);

  stroke(innerFrame);
  strokeWeight(1);
  rect(x + 2.5, y + 2.5, size - 5, size - 5, max(0, cornerR - 2));
}

// ==================== 共用單張直立卡片繪製函式 ====================
void drawSingleCardVisual(Card c, float cx, float cy, float cw, float ch, boolean hover) {
  pushMatrix();
  if (hover) translate(0, -10);

  noStroke();
  fill(0, 0, 0, 120);
  rect(cx + 5, cy + 6, cw, ch, 10);

  int borderStyle = 1;
  if (c.value >= 4 && c.value <= 5) borderStyle = 2;
  else if (c.value >= 6 && c.value <= 7) borderStyle = 3;
  else if (c.value == 8) borderStyle = 4;

  PImage art = cardArt[c.value];
  if (art != null) {
    image(art, cx, cy, cw, ch);

    noStroke();
    fill(20, 12, 10, 210);
    rect(cx, cy + ch - 64, cw, 64, 0, 0, 10, 10);

    fill(255, 215, 0);
    stroke(40, 20, 10);
    strokeWeight(1.5);
    ellipse(cx + 18, cy + 18, 26, 26);
    fill(40, 20, 10);
    textAlign(CENTER, CENTER);
    textSize(15);
    text(c.value, cx + 18, cy + 17);

    fill(255, 235, 180);
    textAlign(LEFT, TOP);
    textSize(13.5);
    text(c.name.substring(2), cx + 8, cy + ch - 60);

    fill(235);
    textSize(10);
    text(c.desc, cx + 8, cy + ch - 41, cw - 16, 38);

  } else {
    noStroke();
    fill(245, 238, 220);
    rect(cx, cy, cw, ch, 10);

    fill(c.cardColor);
    rect(cx + 2, cy + 2, cw - 4, 34, 8, 8, 0, 0);

    fill(255, 215, 0);
    ellipse(cx + 20, cy + 19, 24, 24);
    fill(40, 20, 10);
    textAlign(CENTER, CENTER);
    textSize(15);
    text(c.value, cx + 20, cy + 18);

    fill(255);
    textAlign(LEFT, CENTER);
    textSize(15);
    text(c.name.substring(2), cx + 38, cy + 18);

    noFill();
    stroke(180, 150, 90, 120);
    strokeWeight(1);
    ellipse(cx + cw/2, cy + 72, 46, 46);
    fill(180, 150, 90, 150);
    textAlign(CENTER, CENTER);
    textSize(20);
    text(c.value, cx + cw/2, cy + 71);

    fill(60, 45, 35);
    textAlign(LEFT, TOP);
    textSize(11.5);
    text(c.desc, cx + 10, cy + 108, cw - 20, 70);
  }

  drawStyledCardBorder(cx, cy, cw, ch, 10, borderStyle, hover);

  popMatrix();
}

// ==================== 進階卡片外框繪製函式（支援懸浮提亮發光） ====================
void drawStyledCardBorder(float x, float y, float w, float h, float r, int styleMode, boolean isHover) {
  float weight = isHover ? 5.0 : 7.5;
  
  if (styleMode == 4) {
    float wave = (sin(millis() * 0.005) + 1) * 0.5;
    color neonPink = color(255, 20, 147);
    color neonCyan = color(0, 255, 230);
    color currentNeon = lerpColor(neonPink, neonCyan, wave);
    color glowNeon = lerpColor(neonCyan, neonPink, wave);

    if (isHover) {
      currentNeon = lerpColor(currentNeon, color(255), 0.55);
      glowNeon = lerpColor(glowNeon, color(255), 0.55);
    }

    noFill();
    stroke(red(currentNeon), green(currentNeon), blue(currentNeon), isHover ? 180 : 100);
    strokeWeight(isHover ? weight + 6 : weight + 3);
    rect(x, y, w, h, r);

    stroke(currentNeon);
    strokeWeight(weight);
    rect(x, y, w, h, r);

    stroke(glowNeon);
    strokeWeight(1);
    rect(x + 2, y + 2, w - 4, h - 4, max(0, r - 2));
    
  } else {
    color mainMetal;
    color highlightMetal;
    
    if (styleMode == 1) {        // 1. 亮銅色
      mainMetal = color(205, 127, 50);
      highlightMetal = color(245, 185, 130);
    } else if (styleMode == 2) { // 2. 銀色
      mainMetal = color(192, 202, 212);
      highlightMetal = color(245, 250, 255);
    } else {                     // 3. 金黃色
      mainMetal = color(235, 185, 20);
      highlightMetal = color(255, 240, 130);
    }

    if (isHover) {
      mainMetal = lerpColor(highlightMetal, color(255), 0.45);
      highlightMetal = color(255, 255, 245);
      
      noFill();
      stroke(red(mainMetal), green(mainMetal), blue(mainMetal), 140);
      strokeWeight(weight + 5);
      rect(x, y, w, h, r);
    }

    noFill();
    stroke(mainMetal);
    strokeWeight(weight);
    rect(x, y, w, h, r);

    stroke(highlightMetal);
    strokeWeight(isHover ? 1.5 : 1);
    rect(x + 2.5, y + 2.5, w - 5, h - 5, max(0, r - 2));
  }
}

// ==================== 可展開／收合的底部對戰歷史資訊欄 ====================
// ==================== 可展開／收合的底部對戰歷史資訊欄（支援角色文字變色） ====================
void drawLogArea() {
  float logTopY = isLogExpanded ? 290 : 640;
  float logH = height - logTopY;

  fill(20, 12, 12, isLogExpanded ? 248 : 235);
  noStroke();
  rect(0, logTopY, width, logH);

  stroke(212, 175, 55, isLogExpanded ? 220 : 120);
  strokeWeight(isLogExpanded ? 2 : 1.5);
  line(0, logTopY, width, logTopY);

  float toggleBtnW = 165;
  float toggleBtnH = 30;
  float toggleBtnX = width - toggleBtnW - 20;
  float toggleBtnY = logTopY + 8;
  boolean btnHover = (mouseX > toggleBtnX && mouseX < toggleBtnX + toggleBtnW && mouseY > toggleBtnY && mouseY < toggleBtnY + toggleBtnH);

  fill(btnHover ? color(212, 175, 55) : color(55, 35, 30));
  stroke(212, 175, 55);
  strokeWeight(1.5);
  rect(toggleBtnX, toggleBtnY, toggleBtnW, toggleBtnH, 8);

  fill(btnHover ? color(40, 20, 10) : color(255, 235, 175));
  textAlign(LEFT, TOP);
  textSize(14);
  color defaultLogColor = color(230, 210, 160);

  if (isLogExpanded) {
    int maxVisibleLines = 18;
    int endIdx = max(0, gameLog.size() - logScrollOffset);
    int startIdx = max(0, endIdx - maxVisibleLines);
    for (int i = startIdx; i < endIdx; i++) {
      float lineY = logTopY + 52 + (i - startIdx) * 22;
      drawColoredLogLine((i + 1) + ". " + gameLog.get(i), 22, lineY, defaultLogColor);
    }
  } else {
    int start = max(0, gameLog.size() - 5);
    for (int i = start; i < gameLog.size(); i++) {
      drawColoredLogLine("• " + gameLog.get(i), 20, 648 + (i - start) * 20, defaultLogColor);
    }
  }

  textAlign(LEFT, TOP);
  textSize(14);
  color defaultLogColor = color(230, 210, 160);

  if (isLogExpanded) {
    int maxVisibleLines = 18;
    int endIdx = max(0, gameLog.size() - logScrollOffset);
    int startIdx = max(0, endIdx - maxVisibleLines);
    for (int i = startIdx; i < endIdx; i++) {
      float lineY = logTopY + 52 + (i - startIdx) * 22;
      drawColoredLogLine((i + 1) + ". " + gameLog.get(i), 22, lineY, defaultLogColor);
    }
  } else {
    int start = max(0, gameLog.size() - 5);
    for (int i = start; i < gameLog.size(); i++) {
      drawColoredLogLine("• " + gameLog.get(i), 20, 648 + (i - start) * 20, defaultLogColor);
    }
  }
}

// ==================== 資料類別定義 ====================
class Card {
  int value;
  String name;
  String desc;
  color cardColor;

  Card(int val) {
    this.value = val;
    this.name = CARD_NAMES[val];
    this.desc = CARD_DESCS[val];
    if (val == 1) cardColor = color(65, 85, 105);
    else if (val <= 3) cardColor = color(50, 95, 80);
    else if (val <= 5) cardColor = color(85, 65, 115);
    else if (val <= 7) cardColor = color(145, 80, 45);
    else cardColor = color(165, 40, 70);
  }
}

class Player {
  String name;
  boolean isHuman;
  int npcId; // 0=人類玩家，1~5=對應 npc/npc_1.jpg ~ npc_5.jpg
  ArrayList<Card> hand = new ArrayList<Card>();
  ArrayList<Card> discardPile = new ArrayList<Card>();
  boolean isEliminated = false;
  boolean isProtected = false;
  int tokens = 0;

  Player(String name, boolean isHuman, int npcId) {
    this.name = name;
    this.isHuman = isHuman;
    this.npcId = npcId;
  }

  void resetForRound() {
    hand.clear();
    discardPile.clear();
    isEliminated = false;
    isProtected = false;
  }

  int getDiscardSum() {
    int sum = 0;
    for (Card c : discardPile) sum += c.value;
    return sum;
  }

  String getDiscardString() {
    if (discardPile.isEmpty()) return "無";
    StringBuilder sb = new StringBuilder();
    for (Card c : discardPile) {
      sb.append(c.value).append(" ");
    }
    return sb.toString();
  }
}
