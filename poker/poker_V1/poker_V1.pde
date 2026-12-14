import java.util.Collections;

PFont myFont;

// 遊戲狀態：0 = 封面, 1 = 遊戲中, 2 = 遊戲結束結算
final int STATE_START = 0;
final int STATE_PLAYING = 1;
final int STATE_GAME_OVER = 2;
int gameState = STATE_START;

// 遊戲模式：1 = 初始模式（5回合比總分）, 2 = 進階模式（贏家加上對方牌的總分，先到100分獲勝）
final int MODE_BASIC = 1;
final int MODE_ADVANCED = 2;
int gameMode = MODE_BASIC;

final int MAX_ROUNDS = 5;
final int TARGET_SCORE = 100;
int currentRound = 1; // 初始模式使用（1 ~ 5）

final float CARD_W = 96;
final float CARD_H = 138;
final float CARD_GAP = 16;
final float HAND_Y = 335;
final float LIFT_Y = 16;

// 封面雙模式按鈕座標
final float MODE_BTN_W = 240;
final float MODE_BTN_H = 52;
final float BASIC_BTN_X = 125;
final float ADV_BTN_X = 395;
final float MODE_BTN_Y = 355;

// 遊戲中按鈕座標
final float BTN_W = 120;
final float BTN_H = 40;
final float PLAY_BTN_X = 565;
final float PLAY_BTN_Y = 235;
final float RESET_BTN_X = 565;
final float RESET_BTN_Y = 285;

// 結算畫面按鈕座標
final float RETRY_BTN_W = 200;
final float RETRY_BTN_H = 50;
final float RETRY_BTN_X = 280;
final float RETRY_BTN_Y = 365;

Deck deck;
ArrayList<Card> playerHand;
ArrayList<Card> discardPile;

Card playedPlayerCard = null;
Card playedComputerCard = null;
String roundResult = "請選取 1 張手牌，再按「出牌」";
int playerScore = 0;
int computerScore = 0;
boolean roundFinished = false;

void setup() {
  size(760, 500);
  myFont = createFont("Microsoft JhengHei", 22, true);
  textFont(myFont);
  textAlign(CENTER, CENTER);

  initMatchData();
}

void initMatchData() {
  playerScore = 0;
  computerScore = 0;
  currentRound = 1;
  playedPlayerCard = null;
  playedComputerCard = null;
  roundFinished = false;

  if (gameMode == MODE_BASIC) {
    roundResult = "第 1 回合：請選取 1 張手牌，再按「出牌」";
  } else {
    roundResult = "目標 " + TARGET_SCORE + " 分：請選取 1 張手牌，再按「出牌」";
  }

  deck = new Deck();
  deck.shuffle();

  playerHand = new ArrayList<Card>();
  discardPile = new ArrayList<Card>();
  drawNewHand(5);
}

void startGame(int mode) {
  gameMode = mode;
  initMatchData();
  gameState = STATE_PLAYING;
}

void draw() {
  background(28, 94, 58); // 牌桌綠

  if (gameState == STATE_START) {
    drawStartScreen();
  } else if (gameState == STATE_PLAYING) {
    drawPlayingScreen();
  } else if (gameState == STATE_GAME_OVER) {
    drawGameOverScreen();
  }
}

void drawStartScreen() {
  // 裝飾外框
  noFill();
  stroke(255, 224, 102, 120);
  strokeWeight(2);
  rect(55, 45, width - 110, height - 90, 18);

  fill(255, 224, 102);
  textSize(38);
  text("花色倍率比大小(跟電腦)", width / 2.0, 102);

  fill(245);
  textSize(16);
  text("比牌規則：先比「原始點數 (A=1 ～ K=13)」，相同時再比「花色倍率」", width / 2.0, 152);
  text("花色倍率：S (黑桃) x4  |  H (紅心) x3  |  D (方塊) x2  |  C (梅花) x1", width / 2.0, 180);

  fill(220, 245, 230);
  textSize(15);
  text("【初始模式（規則一）】共 5 回合，每勝一回合 +1 分，5 回合結束總分高者勝", width / 2.0, 225);
  text("【進階模式（規則二）】每勝一回合加上「對方牌總分(點數×倍率)」，先達 100 分者勝", width / 2.0, 255);

  fill(255, 224, 102);
  textSize(16);
  text("請選擇遊戲模式開始：", width / 2.0, 315);

  // 「初始模式（規則一）」按鈕
  boolean hoverBasic = isInside(mouseX, mouseY, BASIC_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H);
  fill(hoverBasic ? color(255, 224, 102) : color(245, 185, 25));
  stroke(35);
  strokeWeight(2.5);
  rect(BASIC_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H, 12);

  fill(25);
  textSize(18);
  text("初始模式（規則一）", BASIC_BTN_X + MODE_BTN_W / 2.0, MODE_BTN_Y + MODE_BTN_H / 2.0);

  // 「進階模式（規則二）」按鈕
  boolean hoverAdv = isInside(mouseX, mouseY, ADV_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H);
  fill(hoverAdv ? color(130, 235, 185) : color(72, 199, 142));
  stroke(35);
  strokeWeight(2.5);
  rect(ADV_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H, 12);

  fill(20);
  textSize(18);
  text("進階模式（規則二）", ADV_BTN_X + MODE_BTN_W / 2.0, MODE_BTN_Y + MODE_BTN_H / 2.0);
}

void drawPlayingScreen() {
  // 頂部資訊列
  fill(255);
  textSize(19);
  if (gameMode == MODE_BASIC) {
    int displayRound = min(currentRound, MAX_ROUNDS);
    text("【初始模式】回合：" + displayRound + "/" + MAX_ROUNDS + "  |  玩家：" + playerScore + " 分  VS  電腦：" + computerScore + " 分", width / 2.0, 30);
  } else {
    text("【進階模式｜目標 " + TARGET_SCORE + " 分】玩家：" + playerScore + " 分  VS  電腦：" + computerScore + " 分", width / 2.0, 30);
  }

  textSize(14);
  fill(220, 245, 230);
  text("倍率：S(x4)  H(x3)  D(x2)  C(x1)   |   牌堆剩餘：" + deck.remaining() + " 張   |   棄牌堆：" + discardPile.size() + " 張", width / 2.0, 58);

  // 中央出牌對戰區
  drawBattleZone();

  // 玩家手牌區
  fill(255);
  textSize(17);
  text("玩家手牌（先比點數 A=1～K=13，同點數比花色倍率）", width / 2.0, 305);

  for (int i = 0; i < playerHand.size(); i++) {
    Card c = playerHand.get(i);
    float x = cardX(i);
    float y = cardY(c);
    drawCard(c, x, y, CARD_W, CARD_H, false);
  }

  // 右側操作按鈕
  drawPlayButton();
  drawResetButton();

  // 底部提示列
  textSize(14);
  fill(245);
  text("點擊選牌  |  按 Enter 或點「出牌」  |  按空白鍵補滿 5 張手牌", width / 2.0, 484);
}

void drawGameOverScreen() {
  noFill();
  stroke(255, 255, 255, 110);
  strokeWeight(2);
  rect(65, 50, width - 130, height - 100, 18);

  fill(220, 245, 230);
  textSize(20);
  if (gameMode == MODE_BASIC) {
    text("【初始模式】5 回合比大小結束！", width / 2.0, 105);
  } else {
    text("【進階模式】達成 " + TARGET_SCORE + " 分賽局結束！", width / 2.0, 105);
  }

  // 勝負大字
  textSize(56);
  if (playerScore > computerScore) {
    fill(255, 224, 102);
    text("YOU WIN", width / 2.0, 185);
  } else if (computerScore > playerScore) {
    fill(255, 110, 110);
    text("YOU LOSE", width / 2.0, 185);
  } else {
    fill(255);
    text("DRAW", width / 2.0, 185);
  }

  fill(255);
  textSize(24);
  text("最終總分 — 玩家：" + playerScore + " 分   ：   電腦：" + computerScore + " 分", width / 2.0, 268);

  fill(230);
  textSize(16);
  if (playerScore > computerScore) {
    text("恭喜你獲得這場對決的勝利！", width / 2.0, 312);
  } else if (computerScore > playerScore) {
    text("電腦總分較高，下次再試一次吧！", width / 2.0, 312);
  } else {
    text("雙方總分相同，打成平手！", width / 2.0, 312);
  }

  // 返回模式選擇按鈕
  boolean hover = isInside(mouseX, mouseY, RETRY_BTN_X, RETRY_BTN_Y, RETRY_BTN_W, RETRY_BTN_H);
  fill(hover ? color(255, 224, 102) : color(235));
  stroke(35);
  strokeWeight(2.5);
  rect(RETRY_BTN_X, RETRY_BTN_Y, RETRY_BTN_W, RETRY_BTN_H, 12);

  fill(25);
  textSize(20);
  text("返回模式選擇", RETRY_BTN_X + RETRY_BTN_W / 2.0, RETRY_BTN_Y + RETRY_BTN_H / 2.0);
}

void drawBattleZone() {
  float leftX = width / 2.0 - CARD_W - 45;
  float rightX = width / 2.0 + 45;
  float zoneY = 92;

  textSize(15);
  fill(240);
  text("你的出牌", leftX + CARD_W / 2.0, zoneY - 12);
  text("電腦出牌", rightX + CARD_W / 2.0, zoneY - 12);

  drawSlot(leftX, zoneY, CARD_W, CARD_H);
  drawSlot(rightX, zoneY, CARD_W, CARD_H);

  if (playedPlayerCard != null) {
    drawCard(playedPlayerCard, leftX, zoneY, CARD_W, CARD_H, true);
  }
  if (playedComputerCard != null) {
    drawCard(playedComputerCard, rightX, zoneY, CARD_W, CARD_H, true);
  }

  // 比大小結果文字
  textSize(16);
  if (roundResult.contains("玩家獲勝")) {
    fill(255, 224, 102);
  } else if (roundResult.contains("電腦獲勝")) {
    fill(255, 138, 128);
  } else {
    fill(255);
  }
  text(roundResult, width / 2.0, zoneY + CARD_H + 26);
}

void drawSlot(float x, float y, float w, float h) {
  noFill();
  stroke(255, 255, 255, 90);
  strokeWeight(2);
  rect(x, y, w, h, 10);
}

void drawPlayButton() {
  Card selectedCard = getSelectedCard();
  boolean canPlay = (!roundFinished && selectedCard != null && !playerHand.isEmpty());
  boolean hover = isInside(mouseX, mouseY, PLAY_BTN_X, PLAY_BTN_Y, BTN_W, BTN_H);

  if (!canPlay) {
    fill(110, 125, 118);
  } else if (hover) {
    fill(255, 212, 59);
  } else {
    fill(245, 185, 25);
  }

  stroke(35);
  strokeWeight(2);
  rect(PLAY_BTN_X, PLAY_BTN_Y, BTN_W, BTN_H, 8);

  fill(canPlay ? color(25) : color(200));
  textSize(17);
  text("出牌", PLAY_BTN_X + BTN_W / 2.0, PLAY_BTN_Y + BTN_H / 2.0);
}

void drawResetButton() {
  boolean hover = isInside(mouseX, mouseY, RESET_BTN_X, RESET_BTN_Y, BTN_W, BTN_H);
  fill(hover ? color(220, 235, 255) : color(235));
  stroke(35);
  strokeWeight(2);
  rect(RESET_BTN_X, RESET_BTN_Y, BTN_W, BTN_H, 8);

  fill(25);
  textSize(16);
  text("重新開始", RESET_BTN_X + BTN_W / 2.0, RESET_BTN_Y + BTN_H / 2.0);
}

void mousePressed() {
  if (mouseButton != LEFT) return;

  if (gameState == STATE_START) {
    if (isInside(mouseX, mouseY, BASIC_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H)) {
      startGame(MODE_BASIC);
    } else if (isInside(mouseX, mouseY, ADV_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H)) {
      startGame(MODE_ADVANCED);
    }
    return;
  }

  if (gameState == STATE_GAME_OVER) {
    if (isInside(mouseX, mouseY, RETRY_BTN_X, RETRY_BTN_Y, RETRY_BTN_W, RETRY_BTN_H)) {
      gameState = STATE_START;
    }
    return;
  }

  // STATE_PLAYING
  if (isInside(mouseX, mouseY, PLAY_BTN_X, PLAY_BTN_Y, BTN_W, BTN_H)) {
    playSelectedCard();
    return;
  }

  if (isInside(mouseX, mouseY, RESET_BTN_X, RESET_BTN_Y, BTN_W, BTN_H)) {
    initMatchData();
    return;
  }

  for (int i = playerHand.size() - 1; i >= 0; i--) {
    Card c = playerHand.get(i);
    float x = cardX(i);
    float y = cardY(c);

    if (isInside(mouseX, mouseY, x, y, CARD_W, CARD_H)) {
      boolean wasSelected = c.selected;
      clearSelection();
      c.selected = !wasSelected;
      if (roundFinished) {
        roundFinished = false;
        roundResult = "已重新選牌，請按「出牌」";
      }
      break;
    }
  }
}

void keyPressed() {
  if (gameState == STATE_START) {
    if (key == '1') {
      startGame(MODE_BASIC);
    } else if (key == '2') {
      startGame(MODE_ADVANCED);
    }
    return;
  }

  if (gameState == STATE_GAME_OVER) {
    if (key == ENTER || key == RETURN || key == ' ') {
      gameState = STATE_START;
    }
    return;
  }

  // STATE_PLAYING
  if (key == ENTER || key == RETURN) {
    playSelectedCard();
  } else if (key == ' ') {
    if (roundFinished) {
      roundFinished = false;
      playedPlayerCard = null;
      playedComputerCard = null;
      roundResult = "請選取 1 張手牌，再按「出牌」";
    }
    fillHandTo(5);
  }
}

void playSelectedCard() {
  if (gameState != STATE_PLAYING) {
    return;
  }
  if (gameMode == MODE_BASIC && currentRound > MAX_ROUNDS) {
    return;
  }

  Card chosen = getSelectedCard();
  if (chosen == null) {
    roundResult = "請先點擊選取 1 張手牌！";
    return;
  }

  Card compCard = drawFromDeckSafe();
  if (compCard == null) {
    roundResult = "牌堆已空，請按「重新開始」";
    return;
  }

  // 從手牌移除並放入中央對戰區
  playerHand.remove(chosen);
  chosen.selected = false;

  // 將上一回合打出的牌回收至棄牌堆
  if (playedPlayerCard != null) discardPile.add(playedPlayerCard);
  if (playedComputerCard != null) discardPile.add(playedComputerCard);

  playedPlayerCard = chosen;
  playedComputerCard = compCard;

  int pRank = playedPlayerCard.rank.value;
  int cRank = playedComputerCard.rank.value;
  int pMult = playedPlayerCard.suit.multiplier;
  int cMult = playedComputerCard.suit.multiplier;
  int pTotal = playedPlayerCard.totalValue();
  int cTotal = playedComputerCard.totalValue();

  // 1. 先比原始點數；2. 點數相同再比花色倍率
  if (pRank > cRank || (pRank == cRank && pMult > cMult)) {
    // 玩家獲勝：初始模式 +1 分；進階模式加上「電腦出牌總分（cTotal）」
    int gained = (gameMode == MODE_BASIC) ? 1 : cTotal;
    playerScore += gained;
    String reason = (pRank > cRank)
      ? "點數 " + pRank + " > " + cRank
      : "同點數 " + pRank + "，倍率 x" + pMult + " > x" + cMult;
    roundResult = "玩家獲勝（+" + gained + " 分）！（" + reason + "）";
  } else if (cRank > pRank || (pRank == cRank && cMult > pMult)) {
    // 電腦獲勝：初始模式 +1 分；進階模式加上「玩家出牌總分（pTotal）」
    int gained = (gameMode == MODE_BASIC) ? 1 : pTotal;
    computerScore += gained;
    String reason = (cRank > pRank)
      ? "點數 " + pRank + " < " + cRank
      : "同點數 " + pRank + "，倍率 x" + pMult + " < x" + cMult;
    roundResult = "電腦獲勝（+" + gained + " 分）！（" + reason + "）";
  } else {
    roundResult = "本回合平手！（點數與花色倍率皆相同，雙方皆 +0 分）";
  }

  // 若手牌已空，自動補滿 5 張方便繼續出牌
  if (playerHand.isEmpty()) {
    fillHandTo(5);
  }

  // 檢查結束條件
  if (gameMode == MODE_BASIC) {
    if (currentRound >= MAX_ROUNDS) {
      gameState = STATE_GAME_OVER;
    } else {
      currentRound++;
      roundFinished = false;
    }
  } else {
    if (playerScore >= TARGET_SCORE || computerScore >= TARGET_SCORE) {
      gameState = STATE_GAME_OVER;
    } else {
      roundFinished = false;
    }
  }
}

Card drawFromDeckSafe() {
  if (deck.remaining() == 0) {
    if (discardPile.isEmpty()) {
      return null;
    }
    for (Card c : discardPile) {
      deck.addCard(c);
    }
    discardPile.clear();
    deck.shuffle();
  }
  return deck.draw();
}

void drawNewHand(int count) {
  playerHand.clear();
  fillHandTo(count);
}

void fillHandTo(int targetCount) {
  while (playerHand.size() < targetCount) {
    Card c = drawFromDeckSafe();
    if (c == null) break;
    playerHand.add(c);
  }
}

Card getSelectedCard() {
  for (Card c : playerHand) {
    if (c.selected) return c;
  }
  return null;
}

void clearSelection() {
  for (Card c : playerHand) {
    c.selected = false;
  }
}

boolean isInside(float px, float py, float x, float y, float w, float h) {
  return px >= x && px <= x + w && py >= y && py <= y + h;
}

float cardX(int index) {
  int count = playerHand.size();
  float totalWidth = count * CARD_W + max(0, count - 1) * CARD_GAP;
  float startX = (width - totalWidth) / 2.0 - 45;
  return startX + index * (CARD_W + CARD_GAP);
}

float cardY(Card c) {
  return c.selected ? HAND_Y - LIFT_Y : HAND_Y;
}

void drawCard(Card c, float x, float y, float w, float h, boolean isPlayed) {
  if (!isPlayed && c.selected) {
    noStroke();
    fill(255, 212, 59, 95);
    rect(x - 6, y - 6, w + 12, h + 12, 14);
  }

  fill(!isPlayed && c.selected ? color(255, 253, 232) : color(252));
  stroke(!isPlayed && c.selected ? color(255, 195, 0) : color(40));
  strokeWeight(!isPlayed && c.selected ? 3.5 : 2);
  rect(x, y, w, h, 10);

  boolean isRed = (c.suit == Suit.HEARTS || c.suit == Suit.DIAMONDS);
  fill(isRed ? color(200, 30, 45) : color(25, 25, 25));

  textSize(22);
  text(c.toString(), x + w / 2.0, y + h / 2.0 - 16);
    
//  textSize(12);
//  fill(90);
//  text("倍率 x" + c.suit.multiplier, x + w / 2.0, y + h / 2.0 + 8);

//  textSize(13);
//  fill(35);
//  text("總分: " + c.totalValue(), x + w / 2.0, y + h / 2.0 + 27);

  if (!isPlayed && c.selected) {
    textSize(12);
    fill(180, 115, 0);
    text("已選取", x + w / 2.0, y + h - 13);
  }
}

enum Suit {
  SPADES("S", 4), HEARTS("H", 3), DIAMONDS("D", 2), CLUBS("C", 1);

  final String symbol;
  final int multiplier;

  Suit(String symbol, int multiplier) {
    this.symbol = symbol;
    this.multiplier = multiplier;
  }
}

enum Rank {
  ACE("A", 1), TWO("2", 2), THREE("3", 3), FOUR("4", 4), FIVE("5", 5),
  SIX("6", 6), SEVEN("7", 7), EIGHT("8", 8), NINE("9", 9), TEN("10", 10),
  JACK("J", 11), QUEEN("Q", 12), KING("K", 13);

  final String label;
  final int value;
  Rank(String label, int value) {
    this.label = label;
    this.value = value;
  }
}

class Card {
  final Suit suit;
  final Rank rank;
  boolean selected = false;

  Card(Suit suit, Rank rank) {
    this.suit = suit;
    this.rank = rank;
  }

  int totalValue() {
    return rank.value * suit.multiplier;
  }

  @Override
  public String toString() {
    return suit.symbol + rank.label;
  }
}

class Deck {
  private final ArrayList<Card> cards = new ArrayList<Card>();

  Deck() {
    reset();
  }

  void reset() {
    cards.clear();
    for (Suit suit : Suit.values()) {
      for (Rank rank : Rank.values()) {
        cards.add(new Card(suit, rank));
      }
    }
  }

  void shuffle() {
    Collections.shuffle(cards);
  }

  void addCard(Card c) {
    c.selected = false;
    cards.add(c);
  }

  Card draw() {
    if (cards.isEmpty()) {
      throw new IllegalStateException("牌堆已經沒有牌了");
    }
    return cards.remove(cards.size() - 1);
  }

  int remaining() {
    return cards.size();
  }
}
