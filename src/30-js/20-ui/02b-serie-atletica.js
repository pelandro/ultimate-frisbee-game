/* Indicatori a livello del prato: una stella di lancio e la scia atletica. */
const STREAK_RUN_SPEED=1.4;
const STREAK_ATH=['#763829','#ff9650','#ffe09a'];
const STREAK_STAR=[[0,-7],[3,-2],[11,-2],[5,1],[7,6],[0,3],[-7,6],[-5,1],[-11,-2],[-3,-2]];
function drawAthStreak(p,x,y,speed,together=false){
  if(speed>=STREAK_RUN_SPEED){drawStreakTrail(p,x,y,speed,STREAK_ATH);return;}
  const rx=together?17:14,ry=together?8:5,cy=y+(together?5:1);
  pring(x,cy,rx,ry,PAL.out,3);
  pring(x,cy,rx,ry,STREAK_ATH[1],1);
}
function drawThrowStreak(x,y,hot){
  const color=hot?STREAK_ATH[1]:'#68dcff';
  for(const [stroke,width] of [[PAL.out,3],[color,1]]){
    for(let i=0;i<STREAK_STAR.length;i++){
      const [ax,ay]=STREAK_STAR[i],[bx,by]=STREAK_STAR[(i+1)%STREAK_STAR.length];
      pline(x+ax,y+5+ay,x+bx,y+5+by,stroke,width);
    }
  }
}
function drawStreakTrail(p,x,y,speed,[dark,tone,light]){
  const ux=p.vx/speed,uy=p.vy/speed;
  for(let i=0;i<5;i++){
    const offset=i%2?3:-2;
    const distance=5+i*4+(p.ph%2),width=Math.max(2,8-i);
    const cx=ri(x-ux*distance-uy*offset),cy=ri(y+2-uy*distance+ux*offset);
    px(cx-1,cy-1,width+2,3,dark);
    px(cx,cy,width,1,tone);
    px(cx+width-2,cy,2,1,light);
  }
}
