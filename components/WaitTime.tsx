'use client';
import {useSyncExternalStore} from 'react';
import {Clock3} from 'lucide-react';
const listeners=new Set<()=>void>();let clock=0;let timer:ReturnType<typeof setInterval>|undefined;
function tick(){if(document.hidden)return;clock=Date.now();for(const notify of listeners)notify()}
function subscribe(fn:()=>void){listeners.add(fn);if(listeners.size===1){clock=Date.now();timer=setInterval(tick,30000);document.addEventListener('visibilitychange',tick)}return()=>{listeners.delete(fn);if(!listeners.size){clearInterval(timer);timer=undefined;document.removeEventListener('visibilitychange',tick);clock=0}}}
function snapshot(){return clock}function serverSnapshot(){return 0}
export function WaitTime({created}:{created:string}){const now=useSyncExternalStore(subscribe,snapshot,serverSnapshot);if(!now)return null;const minutes=Math.max(0,Math.floor((now-new Date(created).getTime())/60000));return <span className={'tag '+(minutes>=20?'closed':'')}><Clock3 size={14}/>{minutes} menit{minutes>=20?' · menunggu lama':''}</span>}
