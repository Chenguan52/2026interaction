import java.util.Collections;
import java.util.Arrays;

PFont myFont;

final String SAVE_FILE = "poker_save_data.json";
final String BACKUP_SUBDIR = "backups";
final int MAX_RECENT_MATCHES = 5;
final int MAX_BACKUP_FILES = 15;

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

// 跨場次存檔紀錄
int playerMatchWins = 0;
int computerMatchWins = 0;
int matchDraws = 0;
int basicWins = 0;
int advancedWins = 0;
ArrayList<String> recentMatches = new ArrayList<String>();
boolean currentMatchSaved = false;
boolean isSelectingSaveFile = false;
String saveNotice = "";

final float CARD_W = 96;
final float CARD_H = 138;
final float CARD_GAP = 16;
final float HAND_Y = 335;
final float LIFT_Y = 16;

// 封面雙模式按鈕座標
final float MODE_BTN_W = 230;
final float MODE_BTN_H = 48;
final float BASIC_BTN_X = 135;
final float ADV_BTN_X = 395;
final float MODE_BTN_Y = 382;

// 封面底部功能按鈕座標（「提取存檔」與「清除存檔紀錄」）
final float SUB_BTN_W = 144;
final float SUB_BTN_H = 32;
final float LOAD_SAVE_X = 222;
final float CLEAR_SAVE_X = 394;
final float SUB_BTN_Y = 442;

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

  loadSaveData();
  initMatchData();
}

String getCurrentDateTimeStamp() {
  return year() + "/" + nf(month(), 2) + "/" + nf(day(), 2) + " " + nf(hour(), 2) + ":" + nf(minute(), 2);
}

String getFileNameStamp() {
  return year() + nf(month(), 2) + nf(day(), 2) + "_" + nf(hour(), 2) + nf(minute(), 2) + nf(second(), 2);
}

void parseSaveJSON(JSONObject json, String sourceLabel) {
  recentMatches.clear();
  if (json == null) {
    saveNotice = "存檔內容為空，使用預設紀錄";
    return;
  }

  playerMatchWins = json.getInt("playerMatchWins", 0);
  computerMatchWins = json.getInt("computerMatchWins", 0);
  matchDraws = json.getInt("matchDraws", 0);
  basicWins = json.getInt("basicWins", 0);
  advancedWins = json.getInt("advancedWins", 0);

  JSONArray arr = json.getJSONArray("recentMatches");
  if (arr != null) {
    int limit = min(arr.size(), MAX_RECENT_MATCHES);
    for (int i = 0; i < limit; i++) {
      String entry = arr.getString(i);
      if (entry != null && entry.length() > 0) {
        recentMatches.add(entry);
      }
    }
  }
  saveNotice = "已提取存檔（" + sourceLabel + "）";
}

void loadSaveData() {
  recentMatches.clear();
  File f = dataFile(SAVE_FILE);
  if (!f.exists()) {
    saveGameData();
    saveNotice = "尚未找到存檔，已建立新檔（" + SAVE_FILE + "）";
    return;
  }

  try {
    JSONObject json = loadJSONObject(SAVE_FILE);
    parseSaveJSON(json, SAVE_FILE);
  } catch (Exception e) {
    saveNotice = "存檔讀取失敗，使用預設紀錄";
  }
}

void openSaveFilePicker() {
  if (isSelectingSaveFile) {
    saveNotice = "檔案選擇視窗已開啟";
    return;
  }
  isSelectingSaveFile = true;
  File initialFile = dataFile(SAVE_FILE);
  selectInput("選擇要載入的 JSON 存檔或備份檔：", "onSaveFileSelected", initialFile);
}

public void onSaveFileSelected(File selection) {
  isSelectingSaveFile = false;
  if (selection == null) {
    saveNotice = "已取消提取存檔";
    return;
  }
  loadSaveFromPath(selection.getAbsolutePath());
}

void loadSaveFromPath(String filePath) {
  if (filePath == null || filePath.length() == 0) {
    saveNotice = "已取消提取存檔";
    return;
  }
  File f = new File(filePath);
  if (!f.exists()) {
    saveNotice = "找不到指定的存檔檔案";
    return;
  }
  try {
    JSONObject json = loadJSONObject(f);
    parseSaveJSON(json, f.getName());
  } catch (Exception e) {
    saveNotice = "無法解析該存檔檔案格式";
  }
}

void saveBackupJSON(JSONObject json) {
  try {
    File backupDir = dataFile(BACKUP_SUBDIR);
    if (!backupDir.exists()) {
      backupDir.mkdirs();
    }

    String backupName = "poker_save_backup_" + getFileNameStamp() + ".json";
    File backupFile = new File(backupDir, backupName);
    saveJSONObject(json, backupFile.getAbsolutePath());

    pruneOldBackups(backupDir);
  } catch (Exception e) {
    println("建立備份檔時發生錯誤：" + e.getMessage());
  }
}

void pruneOldBackups(File backupDir) {
  File[] files = backupDir.listFiles();
  if (files == null || files.length <= MAX_BACKUP_FILES) return;

  Arrays.sort(files, (a, b) -> a.getName().compareTo(b.getName()));
  int removeCount = files.length - MAX_BACKUP_FILES;
  for (int i = 0; i < removeCount; i++) {
    files[i].delete();
  }
}

void saveGameData() {
  JSONObject json = new JSONObject();
  json.setInt("playerMatchWins", playerMatchWins);
  json.setInt("computerMatchWins", computerMatchWins);
  json.setInt("matchDraws", matchDraws);
  json.setInt("basicWins", basicWins);
  json.setInt("advancedWins", advancedWins);

  JSONArray arr = new JSONArray();
  int limit = min(recentMatches.size(), MAX_RECENT_MATCHES);
  for (int i = 0; i < limit; i++) {
    arr.setString(i, recentMatches.get(i));
  }
  json.setJSONArray("recentMatches", arr);

  saveJSONObject(json, SAVE_FILE);
  saveBackupJSON(json);
  saveNotice = "已存檔並建立時間備份（" + BACKUP_SUBDIR + "/）";
}

void clearSaveData() {
  playerMatchWins = 0;
  computerMatchWins = 0;
  matchDraws = 0;
  basicWins = 0;
  advancedWins = 0;
  recentMatches.clear();
  saveGameData();
  saveNotice = "已清除紀錄（已先建立備份檔於 " + BACKUP_SUBDIR + "/）";
}

String buildMatchSummary() {
  String modeLabel = (gameMode == MODE_BASIC) ? "規則一" : "規則二";
  String outcomeLabel;
  if (playerScore > computerScore) {
    outcomeLabel = "WIN";
  } else if (computerScore > playerScore) {
    outcomeLabel = "LOSE";
  } else {
    outcomeLabel = "DRAW";
  }
  String stamp = getCurrentDateTimeStamp();
  return "[" + stamp + "] [" + modeLabel + "] " + outcomeLabel + "（玩家 " + playerScore + " : 電腦 " + computerScore + "）";
}

void recordMatchResultIfNeeded() {
  if (currentMatchSaved) return;

  if (playerScore > computerScore) {
    playerMatchWins++;
    if (gameMode == MODE_BASIC) {
      basicWins++;
    } else {
      advancedWins++;
    }
  } else if (computerScore > playerScore) {
    computerMatchWins++;
  } else {
    matchDraws++;
  }

  recentMatches.add(0, buildMatchSummary());
  while (recentMatches.size() > MAX_RECENT_MATCHES) {
    recentMatches.remove(recentMatches.size() - 1);
  }

  currentMatchSaved = true;
  saveGameData();
}

void initMatchData() {
  playerScore = 0;
  computerScore = 0;
  currentRound = 1;
  currentMatchSaved = false;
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
  rect(45, 20, width - 90, height - 34, 16);

  fill(255, 224, 102);
  textSize(32);
  text("花色倍率比大小(跟電腦)", width / 2.0, 52);

  // 存檔戰績卡片
  fill(18, 66, 40, 225);
  stroke(255, 224, 102, 90);
  strokeWeight(1.5);
  rect(75, 76, width - 150, 56, 10);

  fill(255, 232, 130);
  textSize(15);
  text("累積戰績 — 玩家勝場：" + playerMatchWins + " 局  |  電腦勝場：" + computerMatchWins + " 局  |  平手：" + matchDraws + " 局", width / 2.0, 95);

  fill(210, 240, 222);
  textSize(12);
  text("（規則一勝場：" + basicWins + " 局  ／  規則二勝場：" + advancedWins + " 局  ／  " + saveNotice + "）", width / 2.0, 117);

  // 最近 5 場對戰紀錄區塊
  fill(15, 55, 34, 215);
  stroke(255, 255, 255, 65);
  strokeWeight(1.2);
  rect(75, 140, width - 150, 136, 10);

  fill(255, 224, 102);
  textSize(13);
  text("最近 5 場對戰紀錄（含結束日期時間，最新在最上）", width / 2.0, 155);

  if (recentMatches.isEmpty()) {
    fill(200, 220, 208);
    textSize(13);
    text("尚無對戰紀錄，完成一場遊戲後將自動儲存！", width / 2.0, 212);
  } else {
    textSize(12);
    for (int i = 0; i < recentMatches.size(); i++) {
      String item = recentMatches.get(i);
      if (item.contains("WIN")) {
        fill(255, 224, 102);
      } else if (item.contains("LOSE")) {
        fill(255, 145, 145);
      } else {
        fill(235);
      }
      float lineY = 176 + i * 19;
      text((i + 1) + ". " + item, width / 2.0, lineY);
    }
  }

  // 簡要規則提示
  fill(230, 248, 238);
  textSize(12);
  text("先比原始點數(A=1~K=13)，同點數比倍率(S:x4 H:x3 D:x2 C:x1)｜規則一：5回合+1分｜規則二：贏家加對方牌總分，先達100分勝", width / 2.0, 296);

  fill(255, 224, 102);
  textSize(14);
  text("請選擇遊戲模式開始：", width / 2.0, 358);

  // 「初始模式（規則一）」按鈕
  boolean hoverBasic = isInside(mouseX, mouseY, BASIC_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H);
  fill(hoverBasic ? color(255, 224, 102) : color(245, 185, 25));
  stroke(35);
  strokeWeight(2.5);
  rect(BASIC_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H, 12);

  fill(25);
  textSize(17);
  text("初始模式（規則一）", BASIC_BTN_X + MODE_BTN_W / 2.0, MODE_BTN_Y + MODE_BTN_H / 2.0);

  // 「進階模式（規則二）」按鈕
  boolean hoverAdv = isInside(mouseX, mouseY, ADV_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H);
  fill(hoverAdv ? color(130, 235, 185) : color(72, 199, 142));
  stroke(35);
  strokeWeight(2.5);
  rect(ADV_BTN_X, MODE_BTN_Y, MODE_BTN_W, MODE_BTN_H, 12);

  fill(20);
  textSize(17);
  text("進階模式（規則二）", ADV_BTN_X + MODE_BTN_W / 2.0, MODE_BTN_Y + MODE_BTN_H / 2.0);

  // 「提取存檔」按鈕
  boolean hoverLoad = isInside(mouseX, mouseY, LOAD_SAVE_X, SUB_BTN_Y, SUB_BTN_W, SUB_BTN_H);
  fill(hoverLoad ? color(175, 225, 255) : color(135, 198, 245));
  stroke(35);
  strokeWeight(1.5);
  rect(LOAD_SAVE_X, SUB_BTN_Y, SUB_BTN_W, SUB_BTN_H, 8);

  fill(25);
  textSize(12);
  text("提取存檔", LOAD_SAVE_X + SUB_BTN_W / 2.0, SUB_BTN_Y + SUB_BTN_H / 2.0);

  // 「清除存檔紀錄」按鈕
  boolean hoverClear = isInside(mouseX, mouseY, CLEAR_SAVE_X, SUB_BTN_Y, SUB_BTN_W, SUB_BTN_H);
  fill(hoverClear ? color(255, 165, 165) : color(215, 225, 220));
  stroke(35);
  strokeWeight(1.5);
  rect(CLEAR_SAVE_X, SUB_BTN_Y, SUB_BTN_W, SUB_BTN_H, 8);

  fill(30);
  textSize(12);
  text("清除存檔紀錄", CLEAR_SAVE_X + SUB_BTN_W / 2.0, CLEAR_SAVE_Y_TEXT());
}

float CLEAR_SAVE_Y_TEXT() {
  return SUB_BTN_Y + SUB_BTN_H / 2.0;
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
  text("倍率：S(x4)  H(x3)  D(x2)  C(x1)   |   累積勝場：" + playerMatchWins + " 勝   |   牌堆剩餘：" + deck.remaining() + " 張", width / 2.0, 58);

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
  rect(65, 45, width - 130, height - 90, 18);

  fill(220, 245, 230);
  textSize(19);
  if (gameMode == MODE_BASIC) {
    text("【初始模式】5 回合比大小結束！", width / 2.0, 95);
  } else {
    text("【進階模式】達成 " + TARGET_SCORE + " 分賽局結束！", width / 2.0, 95);
  }

  // 勝負大字
  textSize(52);
  if (playerScore > computerScore) {
    fill(255, 224, 102);
    text("YOU WIN", width / 2.0, 165);
  } else if (computerScore > playerScore) {
    fill(255, 110, 110);
    text("YOU LOSE", width / 2.0, 165);
  } else {
    fill(255);
    text("DRAW", width / 2.0, 165);
  }

  fill(255);
  textSize(22);
  text("本局得分 — 玩家：" + playerScore + " 分   ：   電腦：" + computerScore + " 分", width / 2.0, 238);

  fill(255, 232, 130);
  textSize(16);
  text("累積存檔 — 玩家勝場：" + playerMatchWins + " 局  |  電腦勝場：" + computerMatchWins + " 局  |  平手：" + matchDraws + " 局", width / 2.0, 282);

  fill(210, 240, 222);
  textSize(14);
  text(saveNotice, width / 2.0, 314);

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
    } else if (isInside(mouseX, mouseY, LOAD_SAVE_X, SUB_BTN_Y, SUB_BTN_W, SUB_BTN_H)) {
      openSaveFilePicker();
    } else if (isInside(mouseX, mouseY, CLEAR_SAVE_X, SUB_BTN_Y, SUB_BTN_W, SUB_BTN_H)) {
      clearSaveData();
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

  // 檢查結束條件並自動存檔
  if (gameMode == MODE_BASIC) {
    if (currentRound >= MAX_ROUNDS) {
      recordMatchResultIfNeeded();
      gameState = STATE_GAME_OVER;
    } else {
      currentRound++;
      roundFinished = false;
    }
  } else {
    if (playerScore >= TARGET_SCORE || computerScore >= TARGET_SCORE) {
      recordMatchResultIfNeeded();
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

  textSize(12);
  fill(90);
  text("倍率 x" + c.suit.multiplier, x + w / 2.0, y + h / 2.0 + 8);

  textSize(13);
  fill(35);
  text("總分: " + c.totalValue(), x + w / 2.0, y + h / 2.0 + 27);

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
