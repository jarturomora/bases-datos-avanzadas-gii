-- Paso 2 en B: bloquear la fila de Luis después del paso 1 de A.
BEGIN;
UPDATE cuentas SET saldo = saldo + 5 WHERE titular = 'Luis';

-- Paso 4 en B: intentar modificar a Ana mientras A espera.
UPDATE cuentas SET saldo = saldo - 5 WHERE titular = 'Ana';

-- Cuando terminen las dos consultas, cerrar B.
ROLLBACK;
