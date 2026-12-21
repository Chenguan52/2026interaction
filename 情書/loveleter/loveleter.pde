import java.util.ArrayList;
import java.util.Collections;
import java.util.ArrayList;
import java.util.Collections;
import processing.sound.*; // 【新增】匯入 Processing 官方音效函式庫

// ==================== 遊戲狀態列舉 ====================
enum GameState {
  SETUP,            // 選擇人數畫面
  ROUND_START,      // 回合開始發牌
  TURN_DRAW,        // 玩家抽牌
  PLAYER_ACTION,    // 玩家選擇要打出的牌
  SELECT_TARGET,    // 玩家選擇卡牌目標
  GUARD_GUESS,      // 衛兵猜測目標手牌
  AI_TURN,          // AI 思考與行動
  ROUND_END,        // 單局結算
  GAME_OVER         // 全場總冠軍結算
}

GameState currentState = GameState.SETUP;

// ==================== 全域變數 ====================
PImage bgImg; // 外部背景圖片
SoundFile bgm; // 【新增】背景音樂物件
boolean isMuted = false; // 【新增】記錄目前是否靜音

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

String statusMessage = "歡迎來到《情書》模擬器！請選擇遊玩人數。";
ArrayList<String> gameLog = new ArrayList<String>();
int aiTimer = 0;

// 角色名稱與簡述
final String[] CARD_NAMES = {
  "", "1 衛兵", "2 神父", "3 男爵", "4 侍女", "5 王子", "6 國王", "7 伯爵夫人", "8 公主"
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

// ==================== 初始化設定 ====================
void setup() {
  size(1100, 750);
  textFont(createFont("Microsoft JhengHei", 16));
  
  // 載入並縮放背景圖片（若資料夾尚未放入 bg.jpg 則自動忽略，改用備用背景）
  bgImg = loadImage("bg.jpg");
  if (bgImg != null && bgImg.width > 0) {
    bgImg.resize(width, height);
  }
  
  addLog("系統初始化完成。");
}

void draw() {
  drawBackground(); 

  if (currentState == GameState.SETUP) {
    drawSetupScreen();
    return;
  }


  drawTopInfo();
  drawDeckAndRemovedArea();
  drawPlayersArea();
  drawLogArea();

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
    p.isProtected = false; // 輪到自己時解除侍女保護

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
      currentState = GameState.AI_TURN;
    }
  } 
  else if (currentState == GameState.AI_TURN) {
    if (millis() - aiTimer > 1200) {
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
  players.add(new Player("你 (玩家1)", true));
  for (int i = 1; i < totalPlayers; i++) {
    players.add(new Player("電腦 " + i, false));
  }

  roundStarterIndex = 0;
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
    addLog(actor.name + " 獲得侍女保護，直到下回合前免疫效果。");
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
        statusMessage = "【神父效果】你看到 " + target.name + " 的手牌是：" + target.hand.get(0).name;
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

// ==================== 滑鼠點擊互動 ====================
void mousePressed() {
  // 1. 選擇人數畫面
  if (currentState == GameState.SETUP) {
    for (int n = 2; n <= 6; n++) {
      float bx = 230 + (n - 2) * 135;
      float by = 380;
      if (mouseX > bx && mouseX < bx + 110 && mouseY > by && mouseY < by + 60) {
        initGame(n);
      }
    }
    return;
  }

  // 2. 單局結算點擊繼續
  if (currentState == GameState.ROUND_END) {
    currentState = GameState.ROUND_START;
    return;
  }

  // 3. 全場結束點擊重新開始
  if (currentState == GameState.GAME_OVER) {
    currentState = GameState.SETUP;
    return;
  }

  Player human = players.get(0);

  // 4. 玩家選擇要打出的手牌（同步配合升級後的卡片座標與尺寸）
  if (currentState == GameState.PLAYER_ACTION) {
    for (int i = 0; i < human.hand.size(); i++) {
      float cx = 340 + i * 220;
      float cy = 480;
      float cw = 190;
      float ch = 130;
      if (mouseX > cx && mouseX < cx + cw && mouseY > cy && mouseY < cy + ch) {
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
  // 5. 玩家選擇目標玩家
  else if (currentState == GameState.SELECT_TARGET) {
    boolean canSelf = (selectedCardToPlay.value == 5);
    ArrayList<Player> validTargets = getValidTargets(human, canSelf);

    // 檢查是否點擊自己 (王子)
    if (canSelf && mouseX > 220 && mouseX < 880 && mouseY > 420 && mouseY < 620) {
      resolveCardEffect(human, selectedCardToPlay, human, 0);
      return;
    }

    int aiCount = totalPlayers - 1;
    float cardW = 180;
    float spacing = 20;
    float startX = (width - (aiCount * cardW + (aiCount - 1) * spacing)) / 2;

    for (int i = 1; i < totalPlayers; i++) {
      Player p = players.get(i);
      float px = startX + (i - 1) * (cardW + spacing);
      float py = 110;
      if (mouseX > px && mouseX < px + cardW && mouseY > py && mouseY < py + 170) {
        if (validTargets.contains(p)) {
          selectedTarget = p;
          if (selectedCardToPlay.value == 1) {
            statusMessage = "請選擇你要猜測 " + p.name + " 持有的角色號碼 (2~8)：";
            currentState = GameState.GUARD_GUESS;
          } else {
            resolveCardEffect(human, selectedCardToPlay, p, 0);
          }
        } else {
          statusMessage = "⚠️ 該玩家已出局或受侍女保護，請選擇其他目標！";
        }
      }
    }
  }
  // 6. 衛兵猜牌按鈕點擊
  else if (currentState == GameState.GUARD_GUESS) {
    for (int v = 2; v <= 8; v++) {
      float bx = 175 + (v - 2) * 110;
      float by = 330;
      if (mouseX > bx && mouseX < bx + 95 && mouseY > by && mouseY < by + 55) {
        resolveCardEffect(human, selectedCardToPlay, selectedTarget, v);
      }
    }
  }
}

// ==================== 畫面繪製函式 ====================
void drawBackground() {
  if (bgImg != null && bgImg.width > 0) {
    image(bgImg, 0, 0);
    // 加上一層微暗遮罩，確保文字與卡片清晰可讀
    fill(0, 0, 0, 75);
    noStroke();
    rect(0, 0, width, height);
  } else {
    // 備用方案：皇家深紅絨布聚光燈漸層
    noStroke();
    for (int r = max(width, height); r > 0; r -= 25) {
      float ratio = map(r, 0, max(width, height), 0, 1);
      fill(lerpColor(color(115, 25, 40), color(35, 10, 18), ratio));
      ellipse(width/2, height/2, r * 1.4, r);
    }
  }

  // 桌邊金色裝飾雙線框（非設定畫面時顯示）
  if (currentState != GameState.SETUP) {
    noFill();
    stroke(212, 175, 55, 110);
    strokeWeight(2);
    rect(15, 65, width - 30, height - 210, 16);
  }
}

void drawSetupScreen() {
  fill(255, 240, 200);
  textAlign(CENTER, CENTER);
  textSize(42);
  text("《情書 Love Letter》桌遊模擬器", width/2, 180);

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
  // 繪製上方 AI 玩家區塊（搭配暖木色與淡金邊框）
  int aiCount = totalPlayers - 1;
  float cardW = 180;
  float spacing = 20;
  float startX = (width - (aiCount * cardW + (aiCount - 1) * spacing)) / 2;

  for (int i = 1; i < totalPlayers; i++) {
    Player p = players.get(i);
    float px = startX + (i - 1) * (cardW + spacing);
    float py = 110;

    boolean isSelectable = false;
    if (currentState == GameState.SELECT_TARGET) {
      isSelectable = getValidTargets(players.get(0), false).contains(p);
    }

    strokeWeight(isSelectable ? 3 : 1.5);
    stroke(isSelectable ? color(0, 255, 170) : color(180, 150, 90));
    fill(p.isEliminated ? color(35, 25, 25, 200) : color(55, 35, 30, 225));
    rect(px, py, cardW, 170, 10);

    fill(p.isEliminated ? 130 : color(255, 245, 225));
    textAlign(CENTER, TOP);
    textSize(17);
    text(p.name + " ❤️" + p.tokens, px + cardW/2, py + 12);

    textSize(14);
    if (p.isEliminated) {
      fill(233, 69, 96);
      text("【已出局】", px + cardW/2, py + 42);
    } else if (p.isProtected) {
      fill(100, 220, 255);
      text("🛡️ 侍女保護中", px + cardW/2, py + 42);
    } else if (currentPlayerIndex == i) {
      fill(255, 215, 0);
      text("▶ 行動中...", px + cardW/2, py + 42);
    }

    fill(210, 195, 175);
    textSize(13);
    text("棄牌(" + p.getDiscardSum() + "): " + p.getDiscardString(), px + 10, py + 75, cardW - 20, 85);
  }

  // 衛兵猜測面板
  if (currentState == GameState.GUARD_GUESS) {
    fill(30, 18, 18, 240);
    stroke(255, 215, 0);
    strokeWeight(2);
    rect(150, 300, 800, 105, 12);
    for (int v = 2; v <= 8; v++) {
      float bx = 175 + (v - 2) * 110;
      float by = 330;
      fill(75, 48, 40);
      stroke(212, 175, 55);
      rect(bx, by, 95, 55, 8);
      fill(255, 245, 225);
      textAlign(CENTER, CENTER);
      textSize(14);
      text(CARD_NAMES[v], bx + 47, by + 27);
    }
  }

  // 繪製下方人類玩家區塊
  Player human = players.get(0);
  fill(45, 28, 24, 220);
  stroke(human.isProtected ? color(100, 220, 255) : color(180, 150, 90));
  strokeWeight(2);
  rect(220, 415, 660, 210, 12);

  fill(255, 245, 225);
  textAlign(LEFT, TOP);
  textSize(18);
  String humanStatus = human.name + "  ❤️ 好感指示物：" + human.tokens + " / " + targetTokens;
  if (human.isProtected) humanStatus += "  [🛡️ 侍女保護中]";
  if (human.isEliminated) humanStatus += "  [💀 本局已出局]";
  text(humanStatus, 240, 425);

  textSize(14);
  fill(210, 195, 175);
  text("你的棄牌堆(總和 " + human.getDiscardSum() + ")：" + human.getDiscardString(), 240, 452);

  // 繪製人類玩家手牌（羊皮紙＋燙金邊框升級版樣式）
  for (int i = 0; i < human.hand.size(); i++) {
    Card c = human.hand.get(i);
    float cx = 340 + i * 220;
    float cy = 480;
    float cw = 190;
    float ch = 130;
    boolean hover = (currentState == GameState.PLAYER_ACTION && mouseX > cx && mouseX < cx + cw && mouseY > cy && mouseY < cy + ch);

    pushMatrix();
    if (hover) translate(0, -8); // 滑鼠懸停時卡片微微浮起

    // 1. 卡片陰影
    noStroke();
    fill(0, 0, 0, 110);
    rect(cx + 5, cy + 6, cw, ch, 12);

    // 2. 羊皮紙米白底色
    fill(245, 238, 220);
    stroke(hover ? color(255, 215, 0) : color(180, 150, 90));
    strokeWeight(hover ? 3 : 2);
    rect(cx, cy, cw, ch, 12);

    // 3. 頂部角色專屬色帶
    noStroke();
    fill(c.cardColor);
    rect(cx + 2, cy + 2, cw - 4, 34, 10, 10, 0, 0);

    // 4. 左上角金色點數徽章
    fill(255, 215, 0);
    ellipse(cx + 22, cy + 19, 26, 26);
    fill(40, 20, 10);
    textAlign(CENTER, CENTER);
    textSize(16);
    text(c.value, cx + 22, cy + 18);

    // 5. 角色名稱（去掉開頭數字與空白，只顯示名稱）
    fill(255);
    textAlign(LEFT, CENTER);
    textSize(17);
    text(c.name.substring(2), cx + 42, cy + 18);

    // 6. 深棕色效果說明文字
    fill(60, 45, 35);
    textAlign(LEFT, TOP);
    textSize(12);
    text(c.desc, cx + 12, cy + 45, cw - 24, 75);

    popMatrix();
  }
}

void drawLogArea() {
  fill(20, 12, 12, 235);
  noStroke();
  rect(0, 635, width, 115);

  fill(230, 210, 160);
  textAlign(LEFT, TOP);
  textSize(14);
  int start = max(0, gameLog.size() - 5);
  for (int i = start; i < gameLog.size(); i++) {
    text("• " + gameLog.get(i), 20, 645 + (i - start) * 20);
  }
}

void addLog(String msg) {
  gameLog.add(msg);
  println(msg);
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
    // 依角色分配色帶顏色
    if (val == 1) cardColor = color(65, 85, 105);       // 衛兵：鋼鐵藍
    else if (val <= 3) cardColor = color(50, 95, 80);   // 神父/男爵：翡翠綠
    else if (val <= 5) cardColor = color(85, 65, 115);  // 侍女/王子：皇室紫
    else if (val <= 7) cardColor = color(145, 80, 45);  // 國王/伯爵夫人：琥珀棕
    else cardColor = color(165, 40, 70);                // 公主：玫瑰紅
  }
}

class Player {
  String name;
  boolean isHuman;
  ArrayList<Card> hand = new ArrayList<Card>();
  ArrayList<Card> discardPile = new ArrayList<Card>();
  boolean isEliminated = false;
  boolean isProtected = false;
  int tokens = 0;

  Player(String name, boolean isHuman) {
    this.name = name;
    this.isHuman = isHuman;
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
