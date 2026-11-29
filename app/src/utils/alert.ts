import { Alert as NativeAlert, Platform, type AlertButton } from 'react-native';

/**
 * Igual que `Alert.alert` de React Native, pero también funciona en la versión web (PC):
 * en el navegador `Alert.alert` de react-native-web no muestra nada, así que se usan los
 * diálogos del navegador. Con una sola acción (más «Cancelar») se usa confirm(); con varias
 * se pregunta por cada una en orden hasta que el usuario acepte una.
 */
function alert(title: string, message?: string, buttons?: AlertButton[]) {
  if (Platform.OS !== 'web') {
    NativeAlert.alert(title, message, buttons);
    return;
  }
  const text = message ? `${title}\n\n${message}` : title;
  const actions = (buttons ?? []).filter((b) => b.style !== 'cancel');
  const cancel = (buttons ?? []).find((b) => b.style === 'cancel');

  if (actions.length === 0) {
    window.alert(text);
    cancel?.onPress?.();
    return;
  }
  if (actions.length === 1 && !cancel) {
    window.alert(text);
    actions[0].onPress?.();
    return;
  }
  for (const a of actions) {
    const prompt = actions.length === 1 ? text : `${text}\n\n¿${a.text ?? 'Aceptar'}?`;
    if (window.confirm(prompt)) {
      a.onPress?.();
      return;
    }
  }
  cancel?.onPress?.();
}

export const Alert = { alert };
