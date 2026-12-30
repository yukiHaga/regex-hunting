import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import isPropValid from '@emotion/is-prop-valid';
import { StyleSheetManager } from 'styled-components';
import './index.css';
import App from './App';
import { StyledEngineProvider, ThemeProvider } from '@mui/material/styles';
import CssBaseline from '@mui/material/CssBaseline';
import theme from './theme/theme';

// styled-components v6はpropsをすべてDOM要素に渡すため、
// v5と同じく、HTML要素にはHTMLの属性として有効なpropsだけを渡す
const shouldForwardProp = (prop: string, target: unknown) =>
  typeof target === 'string' ? isPropValid(prop) : true;

createRoot(document.getElementById('root') as HTMLElement).render(
  <StrictMode>
    <ThemeProvider theme={theme}>
      <CssBaseline />
      <StyledEngineProvider injectFirst>
        <StyleSheetManager shouldForwardProp={shouldForwardProp}>
          <App />
        </StyleSheetManager>
      </StyledEngineProvider>
    </ThemeProvider>
  </StrictMode>,
);
