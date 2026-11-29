import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import { useEffect, useRef, useState } from 'react';
import { ActivityIndicator, StyleSheet, Text, View } from 'react-native';
import { colors, space, type } from '@/theme';
import { AppButton } from './AppButton';
import { LEAFLET_HTML, TIMEOUT_MS, type LeafletMapProps } from './leaflet-page';

export { MARKER, type MapFocus, type MapPlace } from './leaflet-page';

/*
 * Versión web (PC) del mapa: la misma página de Leaflet, dentro de un iframe en vez de una WebView.
 * El iframe con srcdoc comparte origen con la app, así que se le llama directo a setPlaces/setDevice/focusOn,
 * y la página avisa con postMessage al padre. Los enlaces (atribución de OSM) abren en otra pestaña.
 */
const WEB_HTML = LEAFLET_HTML.replace('<head>', '<head><base target="_blank">').replace(
  '<script>function send(t){window.ReactNativeWebView.postMessage(t)}</script>',
  '<script>function send(t){parent.postMessage({ miradorMap: t }, "*")}</script>',
);

type MapWindow = Window & {
  setPlaces?: (p: unknown) => void;
  setDevice?: (p: unknown) => void;
  focusOn?: (f: unknown) => void;
};

/** RF-61 en el navegador: OpenStreetMap + Leaflet; si no carga, se muestra el fallo con Reintentar (RF-65). */
export function LeafletMap({ places, device, focus }: LeafletMapProps) {
  const frame = useRef<HTMLIFrameElement>(null);
  const [attempt, setAttempt] = useState(0);
  const [state, setState] = useState<'loading' | 'ready' | 'ok' | 'error'>('loading');
  const live = state === 'ready' || state === 'ok';
  const settled = state === 'ok' || state === 'error';
  const win = () => frame.current?.contentWindow as MapWindow | null | undefined;

  useEffect(() => {
    const onMessage = (e: MessageEvent) => {
      if (e.source !== frame.current?.contentWindow) return;
      const m = (e.data as { miradorMap?: string } | null)?.miradorMap;
      if (m === 'ready') setState((s) => (s === 'loading' ? 'ready' : s));
      else if (m === 'tiles') setState('ok');
      else if (m === 'error') setState('error');
    };
    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, []);

  useEffect(() => {
    if (settled) return;
    const t = setTimeout(() => setState('error'), TIMEOUT_MS);
    return () => clearTimeout(t);
  }, [settled, attempt]);

  useEffect(() => { if (live) win()?.setPlaces?.(places); }, [live, places]);
  useEffect(() => { if (live) win()?.setDevice?.(device); }, [live, device]);
  useEffect(() => { if (live && focus) win()?.focusOn?.(focus); }, [live, focus]);

  if (state === 'error') {
    return (
      <View style={[styles.box, styles.center]} accessibilityLiveRegion="polite">
        <MaterialCommunityIcons name="map-marker-off-outline" size={30} color={colors.red} />
        <Text style={type.h}>No se pudo cargar el mapa</Text>
        <Text style={[type.small, styles.text]}>El mapa necesita internet. La lista de lugares de abajo sigue disponible.</Text>
        <AppButton label="Reintentar" icon="refresh" variant="outline" compact onPress={() => { setState('loading'); setAttempt((a) => a + 1); }} />
      </View>
    );
  }

  return (
    <View style={styles.box} accessible accessibilityLabel="Mapa del bar, los proveedores y tu posición. La lista de lugares está debajo.">
      <iframe key={attempt} ref={frame} title="Mapa" srcDoc={WEB_HTML} style={{ border: 0, width: '100%', height: '100%' }} />
      {state !== 'ok' && (
        <View style={[StyleSheet.absoluteFill, styles.center]} pointerEvents="none">
          <ActivityIndicator color={colors.ink2} />
          <Text style={type.small}>Cargando mapa…</Text>
        </View>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  box: { height: 420, backgroundColor: colors.face, borderRadius: 10, overflow: 'hidden' },
  center: { alignItems: 'center', justifyContent: 'center', gap: space.sm, padding: space.lg },
  text: { textAlign: 'center' },
});
