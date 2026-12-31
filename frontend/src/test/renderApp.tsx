import { render } from '@testing-library/react';
import App from '../App';
import { AppProviders } from '../AppProviders';

export const renderApp = (path: string) => {
  window.history.pushState({}, '', path);
  return render(
    <AppProviders>
      <App />
    </AppProviders>,
  );
};
