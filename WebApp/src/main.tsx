import React from 'react';
import { createRoot } from 'react-dom/client';
import { HashRouter } from 'react-router-dom';
import App from './App';
import './style.css';

const confirmed = new URLSearchParams(location.search).has('email-confirmed');
const queryError = new URLSearchParams(location.search).get('error_description');
const hashError = new URLSearchParams(location.hash.replace(/^#/, '')).get('error_description');
const verificationError = queryError || hashError;
createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    {confirmed ? <main className="center"><div className="join-card"><div className="eyebrow">OW MIX MANAGER</div><h1>{verificationError ? 'Ошибка подтверждения' : 'Email подтверждён'}</h1><p>{verificationError || 'Вернитесь в приложение и нажмите «Войти».'}</p></div></main> : <HashRouter><App /></HashRouter>}
  </React.StrictMode>
);
