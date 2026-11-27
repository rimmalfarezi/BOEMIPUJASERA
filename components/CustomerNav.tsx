'use client';
import Link from 'next/link';
import {usePathname} from 'next/navigation';
import {Home,UtensilsCrossed,ShoppingBag,ReceiptText,LogIn} from 'lucide-react';
import {useCart} from '@/features/cart';
const links=[{href:'/',label:'Beranda',icon:Home},{href:'/menu',label:'Menu',icon:UtensilsCrossed},{href:'/cart',label:'Keranjang',icon:ShoppingBag},{href:'/orders',label:'Riwayat',icon:ReceiptText}];
export function CustomerNav(){const path=usePathname();if(/^\/(admin|merchant)(\/|$)/.test(path))return null;return <CustomerLinks path={path}/>;}
function CustomerLinks({path}:{path:string}){const count=useCart(s=>s.lines.reduce((n,l)=>n+l.quantity,0));return <header className="customer-header no-print"><div className="nav"><Link className="brand" href="/"><span className="brand-mark"><UtensilsCrossed size={20}/></span><span>BOEMI<span className="brand-sub">PUJASERA</span></span></Link><nav className="customer-nav" aria-label="Navigasi pelanggan">{links.map(({href,label,icon:Icon})=>{const active=href==='/'?path==='/':path.startsWith(href)||(href==='/cart'&&path==='/checkout')||(href==='/orders'&&path.startsWith('/receipt'));return <Link key={href} href={href} aria-current={active?'page':undefined} className={active?'current':''}><span className="nav-icon"><Icon size={21}/>{href==='/cart'&&count>0&&<span className="nav-count">{count>99?'99+':count}</span>}</span><span>{label}</span></Link>})}</nav><Link className="staff-link" href="/login"><LogIn size={18}/><span>Pengelola</span></Link></div></header>}
