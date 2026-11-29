import { useWindowDimensions } from 'react-native';

/** A partir de este ancho (PC o tablet en horizontal) el menú lateral queda fijo. */
export const WIDE_BREAKPOINT = 1024;

/** true en pantallas anchas: el menú lateral se muestra siempre y el contenido se centra. */
export function useWide(): boolean {
  return useWindowDimensions().width >= WIDE_BREAKPOINT;
}
