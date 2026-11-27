'use client';

import {useRef,useState,type FormEvent} from 'react';
import {Captcha} from './Captcha';
import {browserDb} from '@/lib/supabase/browser';

export default function Login(){
  const [token,setToken]=useState('');
  const [busy,setBusy]=useState(false);
  const [attempt,setAttempt]=useState(0);
  const [message,setMessage]=useState('');
  const locked=useRef(false);

  async function submit(event:FormEvent<HTMLFormElement>){
    event.preventDefault();
    if(locked.current||!token)return;
    locked.current=true;
    const form=new FormData(event.currentTarget);
    const captchaToken=token;
    setBusy(true);
    setToken('');
    setMessage('');
    let navigating=false;
    try{
      const c=browserDb();
      const {data,error}=await c.auth.signInWithPassword({
        email:String(form.get('email')||'').trim(),
        password:String(form.get('password')||''),
        options:{captchaToken},
      });
      if(error||!data.user){
        setMessage(error?.code==='captcha_failed'?'Verifikasi keamanan kedaluwarsa atau sudah digunakan. Tunggu verifikasi baru dan coba lagi.':'Login gagal. Periksa email dan kata sandi atau coba lagi.');
        return;
      }
      const {data:profile,error:profileError}=await c.from('profiles').select('role,active').eq('id',data.user.id).maybeSingle();
      if(profileError||!profile?.active||!['super_admin','merchant'].includes(profile.role)){
        await c.auth.signOut();
        setMessage('Akun tidak memiliki akses pengelola atau profil gagal dimuat.');
        return;
      }
      // This selects the destination only. Server-side manager() and RLS still enforce access.
      window.location.replace(profile.role==='super_admin'?'/admin':'/merchant');
      navigating=true;
    }catch{
      setMessage('Koneksi login gagal. Coba lagi setelah verifikasi baru.');
    }finally{
      if(!navigating){
        setToken('');
        setAttempt(value=>value+1);
        setBusy(false);
        locked.current=false;
      }
    }
  }

  return <form className="stack" onSubmit={submit} aria-busy={busy}>
    <label>Email<input name="email" type="email" required autoComplete="username" disabled={busy}/></label>
    <label>Kata sandi<input name="password" type="password" required autoComplete="current-password" disabled={busy}/></label>
    <Captcha key={attempt} onToken={setToken}/>
    {message&&<p className="error" role="alert">{message}</p>}
    <button type="submit" disabled={!token||busy}>{busy?'Memproses...':'Masuk'}</button>
  </form>;
}
