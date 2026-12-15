-- Paso 1 en A: abrir la transacción y hacer la primera lectura.
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT saldo FROM cuentas WHERE titular = 'Ana';

-- Paso 3 en A: B ha actualizado y aún no ha confirmado.
SELECT saldo FROM cuentas WHERE titular = 'Ana';

-- Paso 4 en A: B ya ha ejecutado COMMIT. Ejecuta primero el SELECT.
SELECT saldo FROM cuentas WHERE titular = 'Ana';
COMMIT;
