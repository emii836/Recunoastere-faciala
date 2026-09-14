clc; clear; close all;
disp(' Sistem inteligent MATLAB + Arduino (IoT + Face Recognition)');


NUM_FRAMES = 10;
MIN_CONFIDENCE = 60;

AUTHORIZED_USERS = [
    "child-817373_640"
    "18-11-04CLA_2833v"
    "utilizator"
    "portret_autorizat"
]; % o mica baza de date 


cam = webcam; %initializare camera

arduino = serialport("COM5", 9600); %deschidere port de comunicare
pause(2);

faceDetector = vision.CascadeObjectDetector(); % captare imagine
load('modelRecunoastere.mat', 'model');

figure;
accessGranted = false; % se pleaca cu premiza ca nu este recunoscut utilizatorul(logica inversa)

accessLog = 'log_acces.txt'; %inregistrare istoric intr-un fisier anexa al proiectului

% faza de recunoastere faciala
while ~accessGranted

    votes = strings(1, NUM_FRAMES);

    disp(' Analiza faciala...');

    for i = 1:NUM_FRAMES

        img = snapshot(cam);
        bbox = step(faceDetector, img);

        imshow(img); drawnow;

        if ~isempty(bbox)

            face = imcrop(img, bbox(1,:));
            face = imresize(rgb2gray(face), [64 64]);

            features = getFeatures(face);

            votes(i) = string(predict(model, features));

        else
            votes(i) = "none";
        end

        pause(0.15);
    end

    votes(votes=="none") = [];

    if isempty(votes)
        continue;
    end

    %% vot majoritar
    uniqueLabels = unique(votes);
    counts = zeros(size(uniqueLabels));

    for k = 1:numel(uniqueLabels)
        counts(k) = sum(votes == uniqueLabels(k));
    end

    [count, idx] = max(counts);
    winner = uniqueLabels(idx);

    confidence = count / NUM_FRAMES * 100;

    disp(['', winner, ' | ', num2str(confidence), '%']);

    %% DECIZIE
    if confidence >= MIN_CONFIDENCE && any(winner == AUTHORIZED_USERS)

        accessGranted = true;

        disp(' ACCES PERMIS');

        % LOG
        fid = fopen(accessLog,'a');
        fprintf(fid,'ACCES PERMIS %s | %s\n', winner, datestr(now));
        fclose(fid);

        % ALERTA
        beep;

    else

        disp(' ACCES RESPINS');
        beep;
    end
end


%  prelucrarea datelor de la modulul senzor dht11
disp(' Pornire citire senzori Arduino...');
numSamples = 20;
tempVals = zeros(1,numSamples);
humVals  = zeros(1,numSamples);
figure;
for i = 1:numSamples
    writeline(arduino,"READ_SENSOR");
    pause(1);
    if arduino.NumBytesAvailable > 0
        data = readline(arduino);
        disp(['Arduino: ', data]);
        tokens = regexp(data,'T=(\d+\.?\d*);H=(\d+\.?\d*)','tokens');
        if ~isempty(tokens)
            tempVals(i) = str2double(tokens{1}{1});
            humVals(i)  = str2double(tokens{1}{2});
            subplot(2,1,1);
            plot(tempVals(1:i),'-o');
            title('Temperatura');
            ylabel('°C'); grid on;
            subplot(2,1,2);
            plot(humVals(1:i),'-o');
            title('Umiditate');
            ylabel('%'); grid on;
        end
    end
end

disp(' Sistem finalizat');

% cleanup
clear cam arduino;
