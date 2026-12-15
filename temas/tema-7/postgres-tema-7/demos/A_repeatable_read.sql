-- Paso 1 en A: abrir la transacción y tomar la primera instantánea.
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT saldo FROM cuentas WHERE titular = 'Ana';

-- Paso 3 en A: releer después del COMMIT de B y observar el resultado.
SELECT saldo FROM cuentas WHERE titular = 'Ana';

-- Cerrar A y ejecutar la última lectura por separado.
COMMIT;
SELECT saldo FROM cuentas WHERE titular = 'Ana';
