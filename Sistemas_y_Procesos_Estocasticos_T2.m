%% Trabajo 2 - Sistemas y Procesos Estocásticos
clear; clc; close all;

%% Parámetros del LFSR
m      = 7;                 % longitud del registro
taps   = [7 4 3 2];         % posiciones con realimentación
state0 = [1 0 0 0 0 0 0];   % estado inicial (FF1 ... FF7)

N_period = 2^m - 1;         % periodo máximo teórico

fprintf('--- PARTE 1: LFSR m = 7, taps [7 4 3 2] ---\n');
fprintf('Estado inicial: [%s]\n', num2str(state0));
fprintf('Periodo teórico: %d bits\n\n', N_period);

%% 1) Generar un período completo

state           = state0;
seq_per         = zeros(1, N_period);
state_penultimo = [];    % estado en el paso N_period - 1

for n = 1:N_period
    % salida del LFSR
    seq_per(n) = state(7);

    % bit de realimentación (XOR de los taps)
    feedback = mod(sum(state(taps)), 2);

    % desplazamiento del registro
    state(2:end) = state(1:end-1);
    state(1)     = feedback;

    % guardar el estado en el paso N_period-1
    if n == N_period-1
        state_penultimo = state;
    end
end

% Verificación del período (mostrando 3 estados)
fprintf('--- Verificación del período ---\n');
fprintf('Estado inicial           : [%s]\n', num2str(state0));
fprintf('Estado en paso %3d    : [%s]\n', N_period-1, num2str(state_penultimo));
fprintf('Estado en paso %3d    : [%s]\n', N_period,   num2str(state));


%% 2) Estadísticos en un período
num_unos_per  = sum(seq_per);
num_ceros_per = N_period - num_unos_per;
media_per     = mean(seq_per);

fprintf('--- Estadísticos en un período (%d bits) ---\n', N_period);
fprintf('Número de unos : %d\n', num_unos_per);
fprintf('Número de ceros: %d\n', num_ceros_per);
fprintf('Media (0/1)    : %.4f\n\n', media_per);

%% 3) Generar 10 000 bits
N_bits = 10000;
state  = state0;
seq    = zeros(1, N_bits);

for n = 1:N_bits
    seq(n) = state(7);

    feedback      = mod(sum(state(taps)), 2);
    state(2:end)  = state(1:end-1);
    state(1)      = feedback;
end

num_unos_long  = sum(seq);
num_ceros_long = N_bits - num_unos_long;
media_long     = mean(seq);

fprintf('--- Estadísticos en %d bits ---\n', N_bits);
fprintf('Número de unos : %d\n', num_unos_long);
fprintf('Número de ceros: %d\n', num_ceros_long);
fprintf('Media (0/1)    : %.4f\n', media_long);


%--------------------------------------------------------------------------
%% PARTE 2: Transmisor - Modulación de amplitud (0/1 -> -A / +A)

% Usamos la secuencia de bits generada en la PARTE 1:
%   b[n] = 0 o 1
b = seq;              % b[n] es la secuencia pseudoaleatoria de bits

% Amplitud de la señal modulada
A = 1;                % puedes dejar A = 1 como sugiere el enunciado

% Mapeo de bits a niveles de amplitud:
%   si b = 0 -> s = -A
%   si b = 1 -> s = +A
% Truco:  s = 2*b - 1   (compruébalo: si b=0 -> -1, si b=1 -> +1)
s = 2*b - 1;          % s[n] es la señal modulada en amplitud

% Verificación rápida de niveles
niveles_s = unique(s);   % debería devolver [-1  1]
fprintf('--- PARTE 2: Modulación ---\n');

% Potencia de la señal modulada (estimada a partir de los datos)
Ps_estimada = mean(s.^2);   % promedio de s[n]^2
Ps_teorica  = A^2;          % para A=1, la potencia teórica es 1

fprintf('Potencia teórica de s[n] : %.4f\n', Ps_teorica);
fprintf('Potencia estimada de s[n]: %.4f\n\n', Ps_estimada);


%---------------------------------------------------------------------
%% PARTE 3: Canal de comunicaciones - Ruido blanco Gaussiano (AWGN)

% s[n] ya viene de la PARTE 2 y tiene valores -1 y +1
% Número de muestras:
N_bits = length(s);

% Potencia de la señal (usamos la estimada a partir de los datos)
Ps = mean(s.^2);   % para A=1 debería ser muy cercana a 1

% Valores de SNR en dB (de 0 a 14, en pasos de 2 dB)
SNR_dB = 0:2:14;
numSNR = numel(SNR_dB);

% Reservar matrices para guardar ruido y señales recibidas
W = zeros(numSNR, N_bits);   % ruido w[n] para cada SNR
X = zeros(numSNR, N_bits);   % señal recibida x[n] = s[n] + w[n]
sigma2 = zeros(1, numSNR);   % varianzas usadas

for k = 1:numSNR
    % SNR en escala lineal
    SNR_lin = 10^(SNR_dB(k)/10);
    
    % Varianza del ruido para esa SNR:
    sigma2(k) = Ps / SNR_lin;
    sigma     = sqrt(sigma2(k));
    
    % Generar ruido blanco Gaussiano N(0, sigma^2)
    w = sigma * randn(1, N_bits);
    
    % Señal recibida
    x = s + w;
    
    % Guardar
    W(k, :) = w;
    X(k, :) = x;
end

fprintf('--- PARTE 3: Canal AWGN ---\n');
for k = 1:numSNR
    fprintf('SNR = %2d dB -> varianza del ruido = %.4g\n', ...
        SNR_dB(k), sigma2(k));
end
fprintf('\n');



%----------------------------------------------------------------------
%% PARTE 4: Receptor y cálculo de la probabilidad de error (BER)

BER          = zeros(1, numSNR);   % BER para cada SNR
errores_bits = zeros(1, numSNR);   % número de errores para cada SNR

for k = 1:numSNR
    % x_k es la señal recibida para este SNR (fila k de X)
    x_k = X(k, :);
    
    % Demodulador:
    b_hat = (x_k > 0);    % bits detectados
    
    % Número de errores (comparando con los bits originales b)
    errores_bits(k) = sum(b_hat ~= b);
    
    % Probabilidad de error (Bit Error Rate)
    BER(k) = errores_bits(k) / N_bits;
end

% Mostrar resultados en la consola
fprintf('--- PARTE 4: Receptor y BER ---\n');
for k = 1:numSNR
    fprintf('SNR = %2d dB  sigma^2 = %.4g  Errores = %5d  BER = %.3e\n', ...
        SNR_dB(k), sigma2(k), errores_bits(k), BER(k));
end

%% Gráfica de BER vs SNR (escala logarítmica para BER)
figure;
semilogy(SNR_dB, BER, 'o-', 'LineWidth', 1.5, 'MarkerSize', 6);
grid on;
xlabel('SNR (dB)');
ylabel('Probabilidad de error (BER)');
title('Probabilidad de error en función de la SNR (canal AWGN)');







%% 
%% Visualización: x[n] y s[n] para los primeros 20 símbolos

% aqui se elige que SNR grafciar

k_plot = find(SNR_dB == 0);   %  0, 2, 4... 14

x_k = X(k_plot, :);    % señal recibida para ese SNR

N_plot = 50;
n = 0:N_plot-1;

figure;
stem(n, x_k(1:N_plot), 'filled');
hold on;
stem(n, s(1:N_plot), '--');   % la señal original sin ruido
hold off;

xlabel('n');
ylabel('Amplitud');
title(sprintf('x[n] (recibida) y s[n] (original) - primeros %d símbolos, SNR = %d dB', ...
              N_plot, SNR_dB(k_plot)));
legend('x[n] (recibida)', 's[n] (original)');
grid on;




%% Visualización de bits transmitidos b[n] y bits detectados b_hat[n]

% Elegir el SNR a mostrar (por ejemplo, 0 dB)
k_plot = find(SNR_dB == 0);

x_k     = X(k_plot, :);      % señal recibida para ese SNR
b_hat_k = (x_k > 0);         % bits detectados para ese SNR

N_plot_bits = 100;
n_bits      = 0:N_plot_bits-1;

figure;

% --- Arriba: bits originales b[n] ---
subplot(2,1,1);
stem(n_bits, b(1:N_plot_bits), 'filled');
xlabel('n');
ylabel('b[n]');
title(sprintf('Bits transmitidos b[n] (primeros %d bits, SNR = %d dB)', ...
              N_plot_bits, SNR_dB(k_plot)));
grid on;

% --- Abajo: bits detectados b_hat[n] ---
subplot(2,1,2);
stem(n_bits, b_hat_k(1:N_plot_bits), 'filled');
xlabel('n');
ylabel('b\_hat[n]');
title('Bits detectados b\_hat[n]');
grid on;
