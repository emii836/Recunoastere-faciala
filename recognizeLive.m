clc; clear; close all;
disp('🎥 Recunoastere faciala in timp real');

% Initializare cameră și port serial
cam = webcam;
arduino = serialport("COM3", 9600); 
pause(2); 

% Capturam imaginea
imgTest = snapshot(cam);
imshow(imgTest); title('Imagine capturata');
pause(1);

% Extragem caracteristici
imgTestGray = imresize(rgb2gray(imgTest), [64 64]);
featuresTest = getFeatures(imgTestGray);

% Incarcam modelul de recunoastere
load('modelRecunoastere.mat', 'model');
predictedName = predict(model, featuresTest);

% Afisam rezultatul pe ecran
title(['✅ Recunoscut: ', char(predictedName)]);
disp(['✅ Fata recunoscuta: ', char(predictedName)]);

% Trimitem comenzi către Arduino
if   strcmp(char(predictedName), 'child-817373_640')  || strcmp(char(predictedName), '18-11-04CLA_2833v') || strcmp(char(predictedName), 'utilizator') || strcmp(char(predictedName), 'portret_autorizat') 
    
    writeline(arduino, "LIGHT_ON");      % Aprinde LED-urile
     numSamples = 20;  % cate citiri face de la senzorul 
    tempVals = zeros(1, numSamples);
    humVals = zeros(1, numSamples);

    figure;
    for i = 1:numSamples
        writeline(arduino, "READ_SENSOR");  % trimitem comanda
        pause(1);  % asteptam raspunsul

        if arduino.NumBytesAvailable > 0
            data = readline(arduino);
            disp(['📡 Raspuns de la Arduino: ', data]);

            % Extragem temperatura si umiditatea
            tokens = regexp(data, 'T=(\d+\.?\d*);H=(\d+\.?\d*)', 'tokens');
            if ~isempty(tokens)
                temp = str2double(tokens{1}{1});
                hum = str2double(tokens{1}{2});

                tempVals(i) = temp;
                humVals(i) = hum;

                % Afisam graficul în timp real
                subplot(2,1,1);
                plot(tempVals(1:i), 'r-o');
                title('📈 Temperatură [°C]');
                ylabel('°C'); grid on;

                subplot(2,1,2);
                plot(humVals(1:i), 'b-o');
                title('📈 Umiditate [%]');
                ylabel('%'); grid on;
                xlabel('Citire');
            end
        end
    end

else 
    if   strcmp(char(predictedName), 'black') 
     disp('❌ Acces interzis: fata nu este recunoscută.');
    writeline(arduino, "LOCK");   % Trimite comanda pentru a menține usa încuiată / LED stins
    title('❌ Acces interzis - față necunoscută');
    return; % Iesire din script – nu continuam cu citirea senzorilor
    
    end
end
if  strcmp(char(predictedName), 'child-817373_640') || strcmp(char(predictedName), 'portret_autorizat')
    disp('Buna, Emii');
end


% Curățare resurse
pause(1);
clear cam arduino;

% Functie pentru extragerea caracteristicilor imaginii
function features = getFeatures(imgGray)
    imgGray = double(imgGray);
    meanVal = mean(imgGray(:));
    stdVal = std(imgGray(:));
    dctCoeffs = dct2(imgGray);
    dctLowFreq = dctCoeffs(1:8, 1:8);
    dctVector = dctLowFreq(:)';
    features = [meanVal, stdVal, dctVector];
end
