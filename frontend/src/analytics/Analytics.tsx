import { memo, type ReactNode } from 'react';
// React Router
import { Routes } from "react-router-dom";
// Googleアナリティクス
import { useTracking } from '../hooks/useTracking';

export const Analytics = memo(({children}: {children: ReactNode}) => {
  useTracking(import.meta.env.VITE_G_TRACKING_ID);
  useTracking(import.meta.env.VITE_UA_TRACKING_ID);

  return (
    <Routes>
      {children}
    </Routes>
  );
});