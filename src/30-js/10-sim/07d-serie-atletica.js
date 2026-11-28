/* Un solo tipo per azione: intercetto o handblock, tuffo, presa in salto.
   La terza riuscita dello stesso tipo dà il bonus per cinque mete, compresa quella in corso. */
const ATH_STREAK_N=3,ATH_STREAK_POINTS=5,ATH_STREAK_BONUS=5;
function athKey(p){return p.t===0?p.id:OPP.list.indexOf(p.ro);}
function athBonus(p){
  const team=G.ath?.[p.t];
  if(!team)return 0;
  return (team[athKey(p)]?.until||0)>=G.pointNo?ATH_STREAK_BONUS:0;
}
function athStat(p,k){
  const base=p.s[k];
  return base>=99?base:Math.min(99,base+athBonus(p));
}
function athSuccess(p,kind){
  if(!G.ath||G.drill||G.primi||p.fake)return;
  const key=athKey(p);
  if(key<0)return;
  const team=G.ath[p.t],state=team[key]||(team[key]={dif:0,tuf:0,sal:0,until:0});
  if(++state[kind]<ATH_STREAK_N)return;
  state[kind]=0;
  state.until=G.pointNo+ATH_STREAK_POINTS-1;
}
