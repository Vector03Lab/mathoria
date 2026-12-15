export const validLogin = (s,role) => (role==='teacher'?/^m\d{3}[a-z]\d{3}$/:/^m\d{3}[a-z]\d{4}$/).test(s);
export const stages = [['Дерево',7],['Камень',7],['Железо',8],['Бронза',8],['Серебро',8],['Золото',9],['Кристалл',9],['Легенда',10]];
export function mastered(history,threshold){return history.length>=10 && history.slice(-10).filter(a=>a.correct===true&&a.hint===false).length>=threshold;}
export const assessment = Object.freeze({tasks:10,minutes:25,attemptsPerSectionPerDay:1});
