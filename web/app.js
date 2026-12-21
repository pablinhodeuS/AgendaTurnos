const schedules = {
  'Medicina general': ['09:00', '11:30', '15:00'],
  'Pediatría': ['09:30', '12:00', '16:00'],
  'Dermatología': ['10:00', '14:30', '17:00']
};
const specialty = document.querySelector('#specialty');
const time = document.querySelector('#time');
const feedback = document.querySelector('#feedback');
function updateTimes() {
  time.replaceChildren(new Option('Seleccionar horario', ''));
  for (const hour of schedules[specialty.value] || []) time.add(new Option(hour, hour));
  feedback.textContent = '';
}
specialty.addEventListener('change', updateTimes);
document.querySelectorAll('[data-specialty]').forEach(btn => btn.addEventListener('click', () => {
  specialty.value = btn.dataset.specialty;
  updateTimes();
  time.value = btn.textContent;
  document.querySelector('#solicitud').scrollIntoView();
  time.focus({preventScroll: true});
}));
const form = document.querySelector('#request-form');
form.addEventListener('submit', e => e.preventDefault());
document.querySelector('#simulate').addEventListener('click', () => {
  if (!form.reportValidity()) return;
  feedback.textContent = 'Simulación completada. No se ha creado ninguna reserva.';
});
(async () => {
  const dot = document.querySelector('#status-dot');
  const text = document.querySelector('#status-text');
  const detail = document.querySelector('#status-detail');
  try {
    const response = await fetch('verificacion.html', {cache: 'no-store'});
    if (!response.ok || !(await response.text()).includes('AGENDA_TURNOS_OK')) throw new Error('No disponible');
    dot.classList.add('ok');
    text.textContent = 'Servicio disponible';
    detail.textContent = 'La ruta de verificación respondió correctamente.';
  } catch {
    dot.classList.add('bad');
    text.textContent = 'Servicio no verificado';
    detail.textContent = 'No se pudo confirmar la respuesta de la ruta de verificación.';
  }
})();
