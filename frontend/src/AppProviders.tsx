import isPropValid from '@emotion/is-prop-valid';
import CssBaseline from '@mui/material/CssBaseline';
import { StyledEngineProvider, ThemeProvider } from '@mui/material/styles';
import type { JSX, ReactNode } from 'react';
import { StyleSheetManager } from 'styled-components';
import theme from './theme/theme';

// styled-components v6はpropsをすべてDOM要素に渡すため、
// v5と同じく、HTML要素にはHTMLの属性として有効なpropsだけを渡す
const shouldForwardProp = (prop: string, target: unknown) =>
  typeof target === 'string' ? isPropValid(prop) : true;

export const AppProviders = ({ children }: { children: ReactNode }): JSX.Element => (
  <ThemeProvider theme={theme}>
    <CssBaseline />
    <StyledEngineProvider injectFirst>
      <StyleSheetManager shouldForwardProp={shouldForwardProp}>{children}</StyleSheetManager>
    </StyledEngineProvider>
  </ThemeProvider>
);
