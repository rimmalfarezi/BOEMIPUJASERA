import {Network} from '@/components/Network';
import {CustomerNav} from '@/components/CustomerNav';
import type {Metadata,Viewport} from 'next';
import './globals.css';
export const metadata:Metadata={title:'BOEMI PUJASERA | Satu Tempat, Banyak Rasa',description:'Pusat Jajanan Serba Ada',manifest:'/manifest.webmanifest'};
export const viewport:Viewport={themeColor:'#20362A',viewportFit:'cover'};
export default function Layout({children}:{children:React.ReactNode}){return <html lang="id"><body><a className="skip-link" href="#main-content">Lewati navigasi</a><CustomerNav/><Network/><div id="main-content">{children}</div></body></html>}
