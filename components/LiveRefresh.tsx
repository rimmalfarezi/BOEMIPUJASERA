'use client';
import {useEffect,useState,useRef} from 'react';
import {useRouter} from 'next/navigation';
import {Volume2,VolumeX,RefreshCw} from 'lucide-react';
import {browserDb} from '@/lib/supabase/browser';
export function LiveRefresh({topic}:{topic:string}){
 const router=useRouter();const [status,setStatus]=useState('Menghubungkan');const [sound,setSound]=useState(false);const toggling=useRef(false);const audio=useRef<AudioContext|null>(null);const enabled=useRef(false);const lastPing=useRef(0);
 useEffect(()=>{
  let dead=false,connected=false,dirty=false;let timer:ReturnType<typeof setTimeout>|undefined;const c=browserDb();
  const refresh=()=>{dirty=true;if(dead||document.hidden||!navigator.onLine||timer)return;timer=setTimeout(()=>{timer=undefined;if(!dead&&!document.hidden&&navigator.onLine){dirty=false;router.refresh()}},350)};
  const ping=()=>{const a=audio.current;const now=performance.now();if(document.hidden||!enabled.current||!a||a.state!=='running'||now-lastPing.current<1200)return;lastPing.current=now;const o=a.createOscillator(),g=a.createGain();o.frequency.value=660;g.gain.setValueAtTime(.07,a.currentTime);g.gain.exponentialRampToValueAtTime(.001,a.currentTime+.22);o.connect(g);g.connect(a.destination);o.onended=()=>{o.disconnect();g.disconnect();o.onended=null};o.start();o.stop(a.currentTime+.23)};
  const channel=c.channel(topic,{config:{private:true}}).on('broadcast',{event:'changed'},()=>{if(!dead){refresh();ping()}}).subscribe(s=>{if(dead)return;connected=s==='SUBSCRIBED';setStatus(navigator.onLine?(connected?'Live':'Sinkronisasi berkala'):'Offline');if(connected)refresh()});
  const poll=setInterval(()=>{if(!connected)refresh()},15000);
  const online=()=>{setStatus(connected?'Live':'Menghubungkan');refresh()};const offline=()=>{setStatus('Offline');if(timer){clearTimeout(timer);timer=undefined}};const visible=()=>{if(!document.hidden&&(dirty||!connected))refresh()};
  window.addEventListener('online',online);window.addEventListener('offline',offline);document.addEventListener('visibilitychange',visible);
  return()=>{dead=true;clearInterval(poll);if(timer)clearTimeout(timer);window.removeEventListener('online',online);window.removeEventListener('offline',offline);document.removeEventListener('visibilitychange',visible);void c.removeChannel(channel)};
 },[topic,router]);
 useEffect(()=>()=>{enabled.current=false;const a=audio.current;audio.current=null;if(a&&a.state!=='closed')void a.close().catch(()=>{})},[]);
 async function toggle(){if(toggling.current)return;toggling.current=true;try{if(enabled.current){enabled.current=false;setSound(false);if(audio.current?.state==='running')await audio.current.suspend().catch(()=>{});return}try{audio.current??=new AudioContext();const a=audio.current;await a.resume();if(audio.current!==a)return;enabled.current=true;setSound(true)}catch{enabled.current=false;setSound(false)}}finally{toggling.current=false}}
 return <div className="row live-controls no-print"><span className={'tag connection '+(status==='Live'?'connected':status==='Offline'?'closed':'')} role="status"><span className="status-dot"/>{status}</span><button className="secondary icon-button" aria-label="Muat ulang data" title="Muat ulang data" onClick={()=>router.refresh()}><RefreshCw size={18}/></button><button className="secondary" aria-pressed={sound} onClick={()=>void toggle()}>{sound?<Volume2 size={18}/>:<VolumeX size={18}/>}<span>{sound?'Suara aktif':'Aktifkan suara'}</span></button></div>
}
