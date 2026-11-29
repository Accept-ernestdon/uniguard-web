'use client';

import { FormEvent, ReactNode, useEffect, useState } from 'react';
import { ShieldCheck, KeyRound, LogOut, LoaderCircle } from 'lucide-react';
import { supabase } from '@/lib/supabase';

type Stage = 'loading' | 'login' | 'enroll' | 'verify' | 'blocked' | 'ready';

export default function AuthGate({ children }: { children: ReactNode }) {
  const [stage, setStage] = useState<Stage>('loading');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [code, setCode] = useState('');
  const [factorId, setFactorId] = useState('');
  const [qr, setQr] = useState('');
  const [secret, setSecret] = useState('');
  const [message, setMessage] = useState('');
  const [busy, setBusy] = useState(false);
  const [displayName, setDisplayName] = useState('');
  const [role, setRole] = useState('');

  const inspectSession = async () => {
    if (!supabase) { setStage('blocked'); setMessage('Supabase is not configured. Add your project URL and publishable key to .env.local, then restart the development server.'); return; }
    const { data: { session } } = await supabase.auth.getSession();
    if (!session) { setStage('login'); return; }
    const { data: profile, error } = await supabase.from('profiles').select('full_name, role, is_active').eq('id', session.user.id).maybeSingle();
    if (error || !profile) { setStage('blocked'); setMessage('Your account is authenticated, but it has no UniGuard profile. Ask the project owner to provision your profile in Supabase.'); return; }
    if (!profile.is_active) { await supabase.auth.signOut(); setStage('login'); setMessage('This account has been deactivated.'); return; }
    setDisplayName(profile.full_name); setRole(String(profile.role).replaceAll('_', ' '));
    const { data: factors } = await supabase.auth.mfa.listFactors();
    const verified = factors?.totp?.find((f) => f.status === 'verified');
    if (!verified) { setStage('enroll'); return; }
    const { data: assurance } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
    if (assurance?.currentLevel !== 'aal2') { setFactorId(verified.id); setStage('verify'); return; }
    setStage('ready');
  };

  useEffect(() => {
    if (!supabase) { setStage('blocked'); setMessage('Supabase is not configured. Add your project URL and publishable key to .env.local, then restart the development server.'); return; }
    void inspectSession();
    const { data: listener } = supabase.auth.onAuthStateChange((_event, session) => {
      if (!session) setStage('login');
      else window.setTimeout(() => { void inspectSession(); }, 0);
    });
    return () => listener.subscription.unsubscribe();
    // Session is intentionally inspected on mount and auth events only.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const signIn = async (e: FormEvent) => {
    e.preventDefault(); if (!supabase) return; setBusy(true); setMessage('');
    const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
    setBusy(false); if (error) setMessage(error.message); else await inspectSession();
  };

  const beginEnrollment = async () => {
    if (!supabase) return; setBusy(true); setMessage('');
    const { data, error } = await supabase.auth.mfa.enroll({ factorType: 'totp', friendlyName: 'UniGuard authenticator' });
    setBusy(false);
    if (error || !data) { setMessage(error?.message || 'Could not start authenticator setup.'); return; }
    setFactorId(data.id); setQr(data.totp.qr_code); setSecret(data.totp.secret);
    setStage('enroll');
  };

  const verifyCode = async (e: FormEvent) => {
    e.preventDefault(); if (!supabase || !factorId) return; setBusy(true); setMessage('');
    const { data: challenge, error: challengeError } = await supabase.auth.mfa.challenge({ factorId });
    if (challengeError || !challenge) { setBusy(false); setMessage(challengeError?.message || 'Could not create MFA challenge.'); return; }
    const { error } = await supabase.auth.mfa.verify({ factorId, challengeId: challenge.id, code: code.replace(/\s/g, '') });
    setBusy(false);
    if (error) { setMessage(error.message); return; }
    setCode(''); await inspectSession();
  };

  const signOut = async () => { if (supabase) await supabase.auth.signOut(); setPassword(''); setCode(''); setStage('login'); };

  if (stage === 'ready') return <><div className="auth-session-bar"><span><ShieldCheck size={15}/> Signed in as <b>{displayName}</b> · {role}</span><button onClick={signOut}><LogOut size={14}/> Sign out</button></div>{children}</>;
  if (stage === 'loading') return <div className="auth-screen"><LoaderCircle className="spin"/> Checking secure session…</div>;

  return <div className="auth-screen"><div className="auth-card">
    <div className="auth-brand"><div className="auth-mark"><ShieldCheck size={26}/></div><div><strong>UniGuard</strong><small>MANAGE. PROTECT. EMPOWER.</small></div></div>
    {stage === 'login' && <><div className="auth-heading"><h1>Secure sign in</h1><p>Sign in with your provisioned university account.</p></div><form onSubmit={signIn} className="auth-form"><label>Email address<input type="email" autoComplete="username" required value={email} onChange={e=>setEmail(e.target.value)} placeholder="you@university.edu"/></label><label>Password<input type="password" autoComplete="current-password" required value={password} onChange={e=>setPassword(e.target.value)} placeholder="Your password"/></label><button className="auth-submit" disabled={busy}>{busy?'Signing in…':'Sign in securely'}</button></form><p className="auth-note">Accounts are created by the project administrator. Public administrator registration is disabled.</p></>}
    {stage === 'enroll' && <><div className="auth-heading"><h1>Set up two-factor authentication</h1><p>Protect your account with Google Authenticator or Microsoft Authenticator.</p></div>{!qr ? <><p className="auth-instruction">Your account does not yet have a verified authenticator. Set one up now to continue.</p><button className="auth-submit" onClick={beginEnrollment} disabled={busy}>{busy?'Preparing setup…':'Set up authenticator'}</button></> : <><ol className="auth-steps"><li>Open your authenticator app and add a new account.</li><li>Scan this QR code, or enter the setup key manually.</li><li>Enter the six-digit code generated by the app.</li></ol><img className="auth-qr" src={qr} alt="Authenticator setup QR code"/><details className="auth-secret"><summary>Can't scan the QR code?</summary><code>{secret}</code></details><form onSubmit={verifyCode} className="auth-form"><label>Six-digit authenticator code<input inputMode="numeric" autoComplete="one-time-code" maxLength={6} required value={code} onChange={e=>setCode(e.target.value.replace(/\D/g,''))} placeholder="000000"/></label><button className="auth-submit" disabled={busy}>{busy?'Verifying…':'Verify and enable MFA'}</button></form></>}</>}
    {stage === 'verify' && <><div className="auth-heading"><h1>Verify it's you</h1><p>Enter the current six-digit code from your authenticator app.</p></div><form onSubmit={verifyCode} className="auth-form"><label>Authenticator code<input inputMode="numeric" autoComplete="one-time-code" maxLength={6} required value={code} onChange={e=>setCode(e.target.value.replace(/\D/g,''))} placeholder="000000"/></label><button className="auth-submit" disabled={busy}>{busy?'Verifying…':'Verify and continue'}</button></form><button className="auth-secondary" onClick={signOut}>Sign out</button></>}
    {stage === 'blocked' && <><div className="auth-heading"><h1>Setup required</h1><p>UniGuard cannot open a protected workspace yet.</p></div><p className="auth-error">{message}</p><button className="auth-secondary" onClick={()=>window.location.reload()}>Try again</button></>}
    {message && stage !== 'blocked' && <p className="auth-error" role="alert">{message}</p>}
    <div className="auth-footer"><KeyRound size={14}/> Protected with Supabase Auth and TOTP multi-factor authentication</div>
  </div></div>;
}
