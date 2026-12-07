PImage bgImg;
PImage imgLeft, imgRight, imgUp, imgDown;
PImage activeCharImg;
PImage meatImg;
PImage obstacleImg; // 自訂障礙物圖片
PImage enemyImg;    // 自訂巡邏敵人圖片

PFont hudFont;

float offsetX = 0;       // 背景左上角 X
float offsetY = 0;       // 背景左上角 Y
float imgScale = 1.0;    // 背景縮放倍率

float charX;             // 角色中心 X（螢幕座標）
float charY;             // 角色中心 Y（螢幕座標）
float charScale = 0.25;  // 角色固定顯示倍率
float charRadius = 24;   // 角色世界座標碰撞半徑（像素）
float moveSpeed = 6;     // 每幀移動速度
float minMargin = 100;   // 角色中心與視窗邊界的最短距離（像素）

float pickupRadius = 60; // 世界座標下的撿起判定半徑（像素）
int collectedCount = 0;  // 已撿起數量
int score = 0;           // 目前分數
int scorePerMeat = 10;   // 每塊 meat 分數
int targetScore = 100;   // 通關目標分數

// 倒數計時與遊戲狀態
float gameDuration = 45.0; // 限時秒數
float timeRemaining = 45.0;
boolean gameOver = false;
boolean isVictory = false;

// 障礙物與敵人扣分、冷卻設定
int obstaclePenalty = 15;
int enemyPenalty = 20;
float hitCooldown = 0.0;
float hitCooldownDuration = 1.2; // 撞擊後冷卻秒數（避免連扣）
float hitFlashTimer = 0.0;       // 撞擊提示閃爍秒數

// 「重來一次」按鈕區域（螢幕座標）
float restartBtnX;
float restartBtnY;
float restartBtnW = 180;
float restartBtnH = 48;

boolean upKey, downKey, leftKey, rightKey;

class AxisResult {
  float offset;
  float charPos;

  AxisResult(float offset, float charPos) {
    this.offset = offset;
    this.charPos = charPos;
  }
}

class MapProp {
  PImage img;
  float worldX, worldY; // 在原始背景圖上的座標（像素）
  float propScale;      // 物件自身縮放倍率

  MapProp(PImage img, float worldX, float worldY, float propScale) {
    this.img = img;
    this.worldX = worldX;
    this.worldY = worldY;
    this.propScale = propScale;
  }

  void display(float offsetX, float offsetY, float bgScale) {
    if (img == null) return;
    float screenX = offsetX + worldX * bgScale;
    float screenY = offsetY + worldY * bgScale;
    float w = img.width * propScale * bgScale;
    float h = img.height * propScale * bgScale;

    imageMode(CENTER);
    image(img, screenX, screenY, w, h);
    imageMode(CORNER);
  }
}

// 支援自訂圖片的障礙物類別
class Obstacle {
  PImage img;
  float worldX, worldY; // 世界座標中心
  float radius;         // 世界座標碰撞半徑

  Obstacle(PImage img, float worldX, float worldY, float radius) {
    this.img = img;
    this.worldX = worldX;
    this.worldY = worldY;
    this.radius = radius;
  }

  void display(float offsetX, float offsetY, float bgScale) {
    float screenX = offsetX + worldX * bgScale;
    float screenY = offsetY + worldY * bgScale;
    float d = radius * 2 * bgScale;

    if (img != null) {
      float aspect = (float) img.height / max(1, img.width);
      float drawW = d;
      float drawH = d * aspect;

      imageMode(CENTER);
      image(img, screenX, screenY, drawW, drawH);
      imageMode(CORNER);
    } else {
      pushStyle();
      ellipseMode(CENTER);
      fill(110, 42, 42, 225);
      stroke(235, 90, 90);
      strokeWeight(max(1.5, 2.5 * bgScale));
      ellipse(screenX, screenY, d, d);

      fill(255, 90, 90);
      noStroke();
      textAlign(CENTER, CENTER);
      textSize(max(10, 14 * bgScale));
      text("-" + obstaclePenalty, screenX, screenY);
      popStyle();
    }
  }
}

// 巡邏敵對角色類別
class PatrolEnemy {
  PImage img;
  float worldX, worldY;   // 當前世界座標
  float startX, startY;   // 巡邏起點
  float endX, endY;       // 巡邏終點
  float speed;            // 每幀移動速度（世界座標像素）
  float radius;           // 碰撞半徑
  boolean movingToEnd = true;

  PatrolEnemy(PImage img, float startX, float startY, float endX, float endY, float speed, float radius) {
    this.img = img;
    this.worldX = startX;
    this.worldY = startY;
    this.startX = startX;
    this.startY = startY;
    this.endX = endX;
    this.endY = endY;
    this.speed = speed;
    this.radius = radius;
  }

  void update(ArrayList<Obstacle> obsList) {
    float targetX = movingToEnd ? endX : startX;
    float targetY = movingToEnd ? endY : startY;

    float dx = targetX - worldX;
    float dy = targetY - worldY;
    float distToTarget = sqrt(dx * dx + dy * dy);

    if (distToTarget <= speed) {
      worldX = targetX;
      worldY = targetY;
      movingToEnd = !movingToEnd;
      return;
    }

    float nextX = worldX + (dx / distToTarget) * speed;
    float nextY = worldY + (dy / distToTarget) * speed;

    boolean blocked = false;
    for (Obstacle obs : obsList) {
      if (dist(nextX, nextY, obs.worldX, obs.worldY) < radius + obs.radius) {
        blocked = true;
        break;
      }
    }

    if (blocked) {
      movingToEnd = !movingToEnd;
    } else {
      worldX = nextX;
      worldY = nextY;
    }
  }

  void display(float offsetX, float offsetY, float bgScale) {
    float screenX = offsetX + worldX * bgScale;
    float screenY = offsetY + worldY * bgScale;
    float d = radius * 2 * bgScale;

    float targetX = movingToEnd ? endX : startX;
    boolean facingLeft = (targetX < worldX);

    if (img != null) {
      float aspect = (float) img.height / max(1, img.width);
      float drawW = d * 1.25;
      float drawH = drawW * aspect;

      pushMatrix();
      translate(screenX, screenY);
      if (facingLeft) {
        scale(-1, 1);
      }
      imageMode(CENTER);
      image(img, 0, 0, drawW, drawH);
      imageMode(CORNER);
      popMatrix();
    } else {
      pushStyle();
      ellipseMode(CENTER);
      fill(210, 45, 45, 235);
      stroke(255, 220, 90);
      strokeWeight(max(1.5, 2.5 * bgScale));
      ellipse(screenX, screenY, d, d);

      float eyeOffsetX = (facingLeft ? -0.35 : 0.35) * radius * bgScale;
      fill(255, 240, 120);
      noStroke();
      ellipse(screenX + eyeOffsetX, screenY - 3 * bgScale, 6 * bgScale, 6 * bgScale);

      fill(255);
      textAlign(CENTER, CENTER);
      textSize(max(10, 12 * bgScale));
      text("敵", screenX, screenY + 4 * bgScale);
      popStyle();
    }
  }
}

ArrayList<MapProp> props = new ArrayList<MapProp>();
ArrayList<Obstacle> obstacles = new ArrayList<Obstacle>();
ArrayList<PatrolEnemy> enemies = new ArrayList<PatrolEnemy>();

void setup() {
  size(800, 600);
  bgImg = loadImage("forest.2.png");
  meatImg = loadImage("meat.png");

  // 自訂障礙物與巡邏敵人圖片
  obstacleImg = loadImage("Trap.png");
  enemyImg    = loadImage("lion.png");

  imgLeft  = loadImage("GreatWolf_west.png");
  imgRight = loadImage("GreatWolf_east.png");
  imgUp    = loadImage("GreatWolf_north.png");
  imgDown  = loadImage("GreatWolf_south.png");

  activeCharImg = (imgLeft != null) ? imgLeft : imgRight;

  restartBtnW = 180;
  restartBtnH = 48;
  restartBtnX = (width - restartBtnW) / 2.0;
  restartBtnY = height / 2.0 + 55;

  hudFont = createFont("Microsoft JhengHei", 13, true);
  if (hudFont != null) {
    textFont(hudFont);
  }

  resetGame();
}

void resetGame() {
  score = 0;
  collectedCount = 0;
  timeRemaining = gameDuration;
  gameOver = false;
  isVictory = false;
  hitCooldown = 0.0;
  hitFlashTimer = 0.0;

  upKey = false;
  downKey = false;
  leftKey = false;
  rightKey = false;

  imgScale = 1.0;
  offsetX = 0;
  offsetY = 0;
  charX = width / 2.0;
  charY = height / 2.0;

  if (imgLeft != null) {
    activeCharImg = imgLeft;
  } else if (imgRight != null) {
    activeCharImg = imgRight;
  }

  initObstacles();
  initEnemies();
  initProps();
}

void updateTimers() {
  float dt = (frameRate > 1) ? (1.0 / frameRate) : (1.0 / 60.0);
  timeRemaining = max(0, timeRemaining - dt);

  if (hitCooldown > 0) {
    hitCooldown = max(0, hitCooldown - dt);
  }
  if (hitFlashTimer > 0) {
    hitFlashTimer = max(0, hitFlashTimer - dt);
  }

  if (timeRemaining <= 0 && !gameOver) {
    gameOver = true;
    isVictory = (score >= targetScore);
  }
}

void draw() {
  background(30);

  if (!gameOver) {
    updateTimers();
    if (!gameOver) {
      updateCameraAndCharacter();
      updateEnemies();
      resolveObstacleCollisions();
      resolveEnemyCollisions();
      collectNearbyProps();
    }
  }

  if (bgImg != null) {
    float drawW = bgImg.width * imgScale;
    float drawH = bgImg.height * imgScale;
    imageMode(CORNER);
    image(bgImg, offsetX, offsetY, drawW, drawH);
  }

  drawObstacles();
  drawProps();
  drawEnemies();

  if (activeCharImg != null) {
    float charW = activeCharImg.width * charScale;
    float charH = activeCharImg.height * charScale;
    imageMode(CENTER);
    if (hitFlashTimer > 0) {
      tint(255, 130, 130);
    }
    image(activeCharImg, charX, charY, charW, charH);
    noTint();
    imageMode(CORNER);
  }

  drawHUD();

  if (gameOver) {
    drawGameOverOverlay();
  }
}

void initObstacles() {
  obstacles.clear();
  if (bgImg == null) return;

  float padding = 110;
  int obsCount = 7;
  float startWorldX = bgImg.width / 2.0;
  float startWorldY = bgImg.height / 2.0;

  for (int i = 0; i < obsCount; i++) {
    float r = random(34, 48);
    float ox = random(padding, max(padding + 1, bgImg.width - padding));
    float oy = random(padding, max(padding + 1, bgImg.height - padding));

    if (dist(ox, oy, startWorldX, startWorldY) < r + charRadius + 90) {
      ox = min(bgImg.width - padding, ox + r + charRadius + 120);
    }
    obstacles.add(new Obstacle(obstacleImg, ox, oy, r));
  }
}

void drawObstacles() {
  for (Obstacle obs : obstacles) {
    obs.display(offsetX, offsetY, imgScale);
  }
}

void initEnemies() {
  enemies.clear();
  if (bgImg == null) return;

  float padding = 100;
  int enemyCount = 4;
  float startWorldX = bgImg.width / 2.0;
  float startWorldY = bgImg.height / 2.0;

  for (int i = 0; i < enemyCount; i++) {
    float r = 26;
    float sx = random(padding, max(padding + 1, bgImg.width - padding));
    float sy = random(padding, max(padding + 1, bgImg.height - padding));

    if (dist(sx, sy, startWorldX, startWorldY) < 160) {
      sx = (sx < startWorldX) ? max(padding, sx - 180) : min(bgImg.width - padding, sx + 180);
    }

    float patrolDist = random(160, 280);
    float ex = sx;
    float ey = sy;
    if (i % 2 == 0) {
      ex = constrain(sx + (random(1) > 0.5 ? patrolDist : -patrolDist), padding, bgImg.width - padding);
    } else {
      ey = constrain(sy + (random(1) > 0.5 ? patrolDist : -patrolDist), padding, bgImg.height - padding);
    }

    float spd = random(2.2, 3.6);
    enemies.add(new PatrolEnemy(enemyImg, sx, sy, ex, ey, spd, r));
  }
}

void updateEnemies() {
  for (PatrolEnemy e : enemies) {
    e.update(obstacles);
  }
}

void drawEnemies() {
  for (PatrolEnemy e : enemies) {
    e.display(offsetX, offsetY, imgScale);
  }
}

void initProps() {
  props.clear();
  if (meatImg == null || bgImg == null) return;

  float padding = 80;
  int spawnCount = 14;
  float startWorldX = bgImg.width / 2.0;
  float startWorldY = bgImg.height / 2.0;

  for (int i = 0; i < spawnCount; i++) {
    float rx = random(padding, max(padding + 1, bgImg.width - padding));
    float ry = random(padding, max(padding + 1, bgImg.height - padding));

    if (dist(rx, ry, startWorldX, startWorldY) < pickupRadius * 2) {
      rx = min(bgImg.width - padding, rx + pickupRadius * 3);
    }

    boolean insideObstacle = false;
    for (Obstacle obs : obstacles) {
      if (dist(rx, ry, obs.worldX, obs.worldY) < obs.radius + 15) {
        insideObstacle = true;
        break;
      }
    }
    if (insideObstacle) {
      rx = min(bgImg.width - padding, rx + 70);
    }

    props.add(new MapProp(meatImg, rx, ry, 0.5));
  }
}

void drawProps() {
  for (MapProp p : props) {
    p.display(offsetX, offsetY, imgScale);
  }
}

void syncCharacterWorldPosition(float charWorldX, float charWorldY) {
  float drawW = bgImg.width * imgScale;
  float drawH = bgImg.height * imgScale;
  float nextCharX = offsetX + charWorldX * imgScale;
  float nextCharY = offsetY + charWorldY * imgScale;

  float effectiveMarginX = min(minMargin, width / 2.0);
  float effectiveMarginY = min(minMargin, height / 2.0);

  if (drawW > width) {
    offsetX = constrain(width / 2.0 - charWorldX * imgScale, width - drawW, 0);
    nextCharX = offsetX + charWorldX * imgScale;
  }
  if (drawH > height) {
    offsetY = constrain(height / 2.0 - charWorldY * imgScale, height - drawH, 0);
    nextCharY = offsetY + charWorldY * imgScale;
  }

  charX = constrain(nextCharX, effectiveMarginX, width - effectiveMarginX);
  charY = constrain(nextCharY, effectiveMarginY, height - effectiveMarginY);
}

void resolveObstacleCollisions() {
  if (imgScale <= 0 || bgImg == null) return;

  float charWorldX = (charX - offsetX) / imgScale;
  float charWorldY = (charY - offsetY) / imgScale;
  boolean collidedThisFrame = false;

  for (Obstacle obs : obstacles) {
    float dx = charWorldX - obs.worldX;
    float dy = charWorldY - obs.worldY;
    float distToObs = sqrt(dx * dx + dy * dy);
    float minAllowedDist = charRadius + obs.radius;

    if (distToObs < minAllowedDist) {
      collidedThisFrame = true;

      float nx = (distToObs > 0.0001) ? (dx / distToObs) : 1;
      float ny = (distToObs > 0.0001) ? (dy / distToObs) : 0;

      float pushOut = minAllowedDist - distToObs;
      charWorldX += nx * pushOut;
      charWorldY += ny * pushOut;
    }
  }

  if (collidedThisFrame) {
    syncCharacterWorldPosition(charWorldX, charWorldY);

    if (hitCooldown <= 0) {
      score = max(0, score - obstaclePenalty);
      hitCooldown = hitCooldownDuration;
      hitFlashTimer = 0.25;
    }
  }
}

void resolveEnemyCollisions() {
  if (imgScale <= 0 || bgImg == null) return;

  float charWorldX = (charX - offsetX) / imgScale;
  float charWorldY = (charY - offsetY) / imgScale;
  boolean hitEnemy = false;

  for (PatrolEnemy e : enemies) {
    float dx = charWorldX - e.worldX;
    float dy = charWorldY - e.worldY;
    float distToEnemy = sqrt(dx * dx + dy * dy);
    float minAllowedDist = charRadius + e.radius;

    if (distToEnemy < minAllowedDist) {
      hitEnemy = true;

      float nx = (distToEnemy > 0.0001) ? (dx / distToEnemy) : 1;
      float ny = (distToEnemy > 0.0001) ? (dy / distToEnemy) : 0;

      float pushOut = (minAllowedDist - distToEnemy) + 18;
      charWorldX = constrain(charWorldX + nx * pushOut, charRadius, bgImg.width - charRadius);
      charWorldY = constrain(charWorldY + ny * pushOut, charRadius, bgImg.height - charRadius);
    }
  }

  if (hitEnemy) {
    syncCharacterWorldPosition(charWorldX, charWorldY);

    if (hitCooldown <= 0) {
      score = max(0, score - enemyPenalty);
      hitCooldown = hitCooldownDuration;
      hitFlashTimer = 0.35;
    }
  }
}

void collectNearbyProps() {
  if (imgScale <= 0 || gameOver) return;

  float charWorldX = (charX - offsetX) / imgScale;
  float charWorldY = (charY - offsetY) / imgScale;

  for (int i = props.size() - 1; i >= 0; i--) {
    MapProp p = props.get(i);
    float d = dist(charWorldX, charWorldY, p.worldX, p.worldY);
    if (d <= pickupRadius) {
      props.remove(i);
      collectedCount++;
      score += scorePerMeat;

      if (score >= targetScore) {
        score = targetScore;
        gameOver = true;
        isVictory = true;
        break;
      }
    }
  }
}

void updateFacingDirection(float dirX, float dirY) {
  if (dirX < 0 && imgLeft != null) {
    activeCharImg = imgLeft;
  } else if (dirX > 0 && imgRight != null) {
    activeCharImg = imgRight;
  } else if (dirY < 0 && imgUp != null) {
    activeCharImg = imgUp;
  } else if (dirY > 0 && imgDown != null) {
    activeCharImg = imgDown;
  }
}

void updateCameraAndCharacter() {
  if (bgImg == null) return;
  float drawW = bgImg.width * imgScale;
  float drawH = bgImg.height * imgScale;

  float dirX = (rightKey ? 1 : 0) - (leftKey ? 1 : 0);
  float dirY = (downKey ? 1 : 0) - (upKey ? 1 : 0);

  if (dirX != 0 || dirY != 0) {
    updateFacingDirection(dirX, dirY);
  }

  AxisResult xRes = stepAxisRelay(dirX, moveSpeed, offsetX, charX, width, drawW, minMargin);
  offsetX = xRes.offset;
  charX = xRes.charPos;

  AxisResult yRes = stepAxisRelay(dirY, moveSpeed, offsetY, charY, height, drawH, minMargin);
  offsetY = yRes.offset;
  charY = yRes.charPos;
}

AxisResult stepAxisRelay(
  float dir,
  float speed,
  float currentOffset,
  float currentCharPos,
  float viewSize,
  float bgSize,
  float margin
) {
  float centerPos = viewSize / 2.0;
  float nextOffset = currentOffset;
  float nextCharPos = currentCharPos;

  if (dir != 0) {
    float desired = dir * speed;

    if (bgSize <= viewSize) {
      nextOffset = (viewSize - bgSize) / 2.0;
      nextCharPos += desired;
    } else {
      float minOffset = viewSize - bgSize;
      float maxOffset = 0;

      boolean returningToCenter =
        (nextCharPos > centerPos && dir < 0) ||
        (nextCharPos < centerPos && dir > 0);

      if (returningToCenter) {
        float prevChar = nextCharPos;
        nextCharPos = (dir < 0)
          ? max(centerPos, nextCharPos + desired)
          : min(centerPos, nextCharPos + desired);

        float usedByChar = abs(nextCharPos - prevChar);
        float remSpeed = max(0, abs(desired) - usedByChar);

        if (remSpeed > 0) {
          nextOffset = constrain(nextOffset - dir * remSpeed, minOffset, maxOffset);
        }
      } else {
        float prevOffset = nextOffset;
        nextOffset = constrain(nextOffset - desired, minOffset, maxOffset);
        float actualBgShift = prevOffset - nextOffset;
        nextCharPos += (desired - actualBgShift);
      }
    }
  }

  float effectiveMargin = min(margin, centerPos);
  nextCharPos = constrain(nextCharPos, effectiveMargin, viewSize - effectiveMargin);

  return new AxisResult(nextOffset, nextCharPos);
}

void keyPressed() {
  if (gameOver) return;

  if (key == CODED) {
    if (keyCode == LEFT)  leftKey = true;
    if (keyCode == RIGHT) rightKey = true;
    if (keyCode == UP)    upKey = true;
    if (keyCode == DOWN)  downKey = true;
  } else if (key == '+' || key == '=') {
    zoomAtCenter(1.15);
  } else if (key == '-') {
    zoomAtCenter(1.0 / 1.15);
  } else if (key == '0') {
    imgScale = 1.0;
    offsetX = 0;
    offsetY = 0;
    charX = width / 2.0;
    charY = height / 2.0;
  } else if (key == 'r' || key == 'R') {
    initProps();
  }
}

void keyReleased() {
  if (key == CODED) {
    if (keyCode == LEFT)  leftKey = false;
    if (keyCode == RIGHT) rightKey = false;
    if (keyCode == UP)    upKey = false;
    if (keyCode == DOWN)  downKey = false;
  }
}

void mousePressed() {
  if (!gameOver) return;

  if (mouseX >= restartBtnX && mouseX <= restartBtnX + restartBtnW &&
      mouseY >= restartBtnY && mouseY <= restartBtnY + restartBtnH) {
    resetGame();
  }
}

void mouseWheel(MouseEvent event) {
  if (gameOver) return;

  float factor = (event.getCount() < 0) ? 1.1 : (1.0 / 1.1);
  zoomAtCenter(factor);
  limitBackgroundOnly();
}

void zoomAtCenter(float factor) {
  float prevScale = imgScale;
  imgScale = constrain(imgScale * factor, 0.2, 5.0);
  float actualFactor = imgScale / prevScale;

  float cx = width / 2.0;
  float cy = height / 2.0;
  offsetX = cx - (cx - offsetX) * actualFactor;
  offsetY = cy - (cy - offsetY) * actualFactor;
}

void limitBackgroundOnly() {
  if (bgImg == null) return;
  float drawW = bgImg.width * imgScale;
  float drawH = bgImg.height * imgScale;

  if (drawW <= width) {
    offsetX = (width - drawW) / 2.0;
  } else {
    offsetX = constrain(offsetX, width - drawW, 0);
  }

  if (drawH <= height) {
    offsetY = (height - drawH) / 2.0;
  } else {
    offsetY = constrain(offsetY, height - drawH, 0);
  }
}

void drawHUD() {
  fill(0, 175);
  noStroke();
  rect(10, 10, 620, 56, 6);

  fill(255);
  textAlign(LEFT, BASELINE);
  textSize(13);
  text("方向鍵移動 | 障礙物-" + obstaclePenalty + "分 / 巡邏敵人-" + enemyPenalty + "分 | +/-縮放 | R重灑meat", 20, 32);

  if (timeRemaining <= 10.0) {
    fill(255, 110, 110);
  } else {
    fill(255, 235, 130);
  }
  text("剩餘時間: " + nf(timeRemaining, 1, 1) + "s  |  ", 20, 52);

  fill(255);
  text("分數: " + score + "/" + targetScore + " | 已撿: " + collectedCount + " | 剩餘meat: " + props.size(), 155, 52);
}

void drawGameOverOverlay() {
  fill(0, 185);
  noStroke();
  rect(0, 0, width, height);

  float boxW = 390;
  float boxH = 230;
  float boxX = (width - boxW) / 2.0;
  float boxY = (height - boxH) / 2.0;

  fill(35, 39, 46);
  stroke(isVictory ? color(255, 205, 60) : color(235, 90, 90));
  strokeWeight(2);
  rect(boxX, boxY, boxW, boxH, 12);

  fill(isVictory ? color(255, 215, 70) : color(255, 115, 115));
  noStroke();
  textAlign(CENTER, CENTER);
  textSize(25);
  text(isVictory ? "遊戲結束！達成 100 分通關" : "時間到！挑戰失敗", width / 2.0, boxY + 52);

  fill(235);
  textSize(15);
  text("最終分數：" + score + " / " + targetScore + " 分（已吃 " + collectedCount + " 塊 meat）", width / 2.0, boxY + 90);
  text("剩餘時間：" + nf(timeRemaining, 1, 1) + " 秒", width / 2.0, boxY + 116);

  boolean isHover = mouseX >= restartBtnX && mouseX <= restartBtnX + restartBtnW &&
                    mouseY >= restartBtnY && mouseY <= restartBtnY + restartBtnH;

  fill(isHover ? color(80, 195, 115) : color(55, 165, 95));
  stroke(255, 220);
  strokeWeight(1.5);
  rect(restartBtnX, restartBtnY, restartBtnW, restartBtnH, 8);

  fill(255);
  noStroke();
  textSize(18);
  text("重來一次", restartBtnX + restartBtnW / 2.0, restartBtnY + restartBtnH / 2.0);

  textAlign(LEFT, BASELINE);
}
