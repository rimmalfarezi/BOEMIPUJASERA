export const orderLabels:Record<string,string>={pending:'Pesanan baru',accepted:'Diterima',preparing:'Diproses',ready:'Siap diantar',delivered:'Diantar',completed:'Selesai',rejected:'Ditolak',cancelled:'Dibatalkan'};
export const paymentLabels:Record<string,string>={unpaid:'Belum bayar',partially_paid:'Bayar sebagian',paid:'Lunas',refunded:'Dikembalikan',voided:'Dibatalkan'};
export function orderLabel(status:string){return orderLabels[status]||status}
export function paymentLabel(status:string){return paymentLabels[status]||status}
