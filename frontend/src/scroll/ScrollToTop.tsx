import { useEffect } from 'react';
import { useLocation } from 'react-router-dom';

export default function ScrollToTop(): null {
  const { pathname } = useLocation();

  // biome-ignore lint/correctness/useExhaustiveDependencies: 画面遷移のたびに実行するため
  useEffect(() => {
    window.scrollTo(0, 0);
  }, [pathname]);

  return null;
}
