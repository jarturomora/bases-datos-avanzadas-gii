-- Paso 2 en B: ejecutar todo mientras A sigue abierta.
BEGIN;
UPDATE cuentas SET saldo = saldo - 50 WHERE titular = 'Ana';
UPDATE cuentas SET saldo = saldo + 50 WHERE titular = 'Luis';
COMMIT;
