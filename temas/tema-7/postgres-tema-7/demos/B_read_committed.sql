-- Paso 2 en B: ejecutar el descuento y el ingreso. Dejar B abierta.
BEGIN;
UPDATE cuentas SET saldo = saldo - 100 WHERE titular = 'Ana';
UPDATE cuentas SET saldo = saldo + 100 WHERE titular = 'Luis';

-- Paso 4 en B: confirmar después de la lectura del paso 3 en A.
COMMIT;
