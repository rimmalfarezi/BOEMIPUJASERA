export type PaymentRow={id:string;outlet_id:string;outlet_order_id:string;amount:number;kind:'payment'|'refund';method:string;created_at:string};
export function summarize(rows:PaymentRow[]){const gross=rows.filter(r=>r.kind==='payment').reduce((s,r)=>s+r.amount,0);const refunds=rows.filter(r=>r.kind==='refund').reduce((s,r)=>s+r.amount,0);return {gross,refunds,net:gross-refunds};}
export function dayKey(date:Date){return new Intl.DateTimeFormat('en-CA',{timeZone:'Asia/Jakarta',year:'numeric',month:'2-digit',day:'2-digit'}).format(date);}
export function chartRows(rows:PaymentRow[]){const map=new Map<string,number>();for(const r of rows){const day=dayKey(new Date(r.created_at));map.set(day,(map.get(day)||0)+(r.kind==='payment'?r.amount:-r.amount))}return [...map].sort(([a],[b])=>a.localeCompare(b)).map(([date,amount])=>({date,amount}));}
export function csvCell(value:unknown){let s=String(value??'');if(/^[\s]*[=+\-@\t\r]/.test(s))s="'"+s;return '"'+s.replaceAll('"','""')+'"';}
