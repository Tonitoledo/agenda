# Agenda para iPhone

Una agenda sencilla para apuntar tareas y eventos y que el móvil te los recuerde.
Todo se guarda **solo en el iPhone**: no hay servidor, no hace falta internet y nadie más ve tus tareas.
Los avisos los programa el propio iPhone, así que suenan aunque la app esté cerrada o el móvil sin cobertura.

## Qué hace

- **Hoy**: lo que tienes hoy y mañana, más lo que se te quedó atrasado. Tocas el círculo para marcarla como hecha.
- **Calendario**: vista de mes con un punto en los días que tienen algo. Tocas un día y ves sus tareas debajo. Desliza a los lados para cambiar de mes.
- **Próximas**: los próximos 60 días, día a día.
- **Repetición**: cada día, de lunes a viernes, cada semana, cada mes o cada año.
- **Aviso**: a la hora, 5/15/30 minutos antes, 1 o 2 horas antes, o el día anterior. En el aviso tienes dos botones: **Hecha ✓** y **Recordar en 10 min**.
- Las tareas sin hora avisan a las 9:00 de ese día.

## 1. Conseguir el archivo de la app (Agenda.ipa)

La app se compila sola en los Mac gratuitos de GitHub cada vez que se sube un cambio.

1. Entra en el repositorio en GitHub, pestaña **Actions**.
2. Abre la última ejecución con el tic verde ("Compilar la app").
3. Abajo, en **Artifacts**, descarga **Agenda-ipa**. Es un .zip: descomprímelo y tendrás `Agenda.ipa`.

## 2. Pasarla al iPhone con Sideloadly (desde el PC)

Solo la primera vez:

1. Instala **iTunes** e **iCloud** descargados de la web de Apple (no las versiones de la Microsoft Store).
2. Instala **Sideloadly** (sideloadly.io).

Cada vez que instales:

1. Conecta el iPhone por cable al PC. Si el móvil pregunta "¿Confiar en este ordenador?", pulsa **Confiar**.
2. Abre Sideloadly, arrastra `Agenda.ipa` a la ventana.
3. Escribe tu **Apple ID** (el correo de tu cuenta de Apple) y pulsa **Start**. Te pedirá la contraseña y, si la tienes activada, el código de verificación que te llega al móvil.
4. Espera a que ponga **Done**.

En el iPhone, solo la primera vez:

1. **Ajustes › Privacidad y seguridad › Modo de desarrollador** → actívalo. El móvil se reinicia; al encenderse confirma con **Activar**.
2. **Ajustes › General › VPN y gestión de dispositivos** → toca tu Apple ID → **Confiar**.
3. Abre **Agenda** y acepta las notificaciones cuando te lo pregunte. Sin eso no te puede avisar.

## 3. Renovarla cada 7 días

Con un Apple ID gratuito, Apple hace que las apps instaladas así caduquen a los 7 días: dejan de abrirse hasta que las vuelves a firmar.

- **Tus tareas no se pierden** al renovar, siempre que no borres la app del iPhone.
- Para renovar, repite el paso 2 con el mismo `Agenda.ipa` y el mismo Apple ID.
- Para no tener que acordarte: Sideloadly tiene una opción de renovado automático (**Automatic refresh**). Con el PC encendido, Sideloadly abierto en segundo plano y el iPhone en la misma Wi-Fi, la renueva solo antes de que caduque.
- Si se te pasa y caduca, no se borra nada: renuévala y vuelve a abrirse con todo dentro.

Con la cuenta de desarrollador de Apple (99 € al año) la firma dura un año, pero no hace falta para usarla tú.

## Cosas a saber

- iOS deja programar como mucho 64 avisos por app. La agenda reparte los huecos: las tareas que se repiten usan un aviso fijo y el resto se van programando según se acercan. Cada vez que abres la app (y de vez en cuando en segundo plano) los vuelve a poner al día.
- Si marcas como hecha una tarea que se repite **antes** de que suene su aviso de ese día, el aviso puede sonar igualmente.
- Si cambias de iPhone o borras la app, las tareas se pierden: no hay copia en ningún servidor.
