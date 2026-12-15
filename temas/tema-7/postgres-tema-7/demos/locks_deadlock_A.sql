-- Paso 1 en A: bloquear la fila de Ana.
BEGIN;
UPDATE cuentas SET saldo = saldo + 10 WHERE titular = 'Ana';

-- Paso 3 en A: esperar a que B ejecute su paso 2 e intentar modificar a Luis.
UPDATE cuentas SET saldo = saldo - 10 WHERE titular = 'Luis';

-- Cuando terminen las dos consultas, cerrar A.
ROLLBACK;
