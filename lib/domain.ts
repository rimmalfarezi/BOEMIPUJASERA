export const transitions:Record<string,string[]>={pending:['accepted','rejected','cancelled'],accepted:['preparing','cancelled'],preparing:['ready'],ready:['delivered'],delivered:['completed'],completed:[],rejected:[],cancelled:[]};
export function parentStatus(states:string[]){if(!states.length)return 'pending';if(states.every(s=>s==='rejected'||s==='cancelled'))return 'cancelled';const live=states.filter(s=>s!=='rejected'&&s!=='cancelled');for(const s of ['pending','accepted','preparing','ready','delivered'])if(live.includes(s))return s;return 'completed';}
export const rupiah=(n:number)=>new Intl.NumberFormat('id-ID',{style:'currency',currency:'IDR',maximumFractionDigits:0}).format(n);

export const forwardStates=['pending','accepted','preparing','ready','delivered','completed'] as const;
export function statusChoices(current:string){const i=forwardStates.findIndex(s=>s===current);return i<0?[]:[...forwardStates.slice(i+1),...(transitions[current]||[]).filter(s=>s==='cancelled'||s==='rejected')];}
