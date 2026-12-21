import React from 'react';
import { createRoot } from 'react-dom/client';
import { HashRouter } from 'react-router-dom';
import App from './App';
import './style.css';

const confirmed = new URLSearchParams(location.search).has('email-confirmed');
createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    {confirmed ? <main className="center"><div className="join-card"><div className="eyebrow">OW MIX DRAFT</div><h1>Email confirmed</h1><p>Return to the desktop app and choose Sign in.</p></div></main> : <HashRouter><App /></HashRouter>}
  </React.StrictMode>
);
