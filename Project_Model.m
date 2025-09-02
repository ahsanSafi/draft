%% Interactive Electron Transport (No functions; slider-controlled bias)
clc; clear; close all;

%% --- Physical/Sim Params (tweak as you like) ---
N      = 300;               % number of electrons (animation points)
L      = 200e-9;            % channel length (meters)
W      = 60e-9;             % channel width (for display only)
q      = 1.602176634e-19;   % electron charge (C)
meff   = 0.26*9.10938356e-31; % effective mass (kg)
kB     = 1.380649e-23;      % Boltzmann const (J/K)
T0     = 300;               % lattice temp (K) baseline
gamma  = 0.02;              % scattering probability per step
dt     = 1e-15;             % time step (s)
steps  = 3000;              % total simulation steps
Vmin   = 0.00;              % slider range (V)
Vmax   = 0.50;
Vinit  = 0.10;              % initial bias (V)

%% --- State variables ---
x  = L*rand(N,1);           % positions across length
y  = W*rand(N,1);           % fixed vertical placement (for animation)
vx = zeros(N,1);            % x-velocity
% small thermal randomization to start (optional)
vx = vx + 5e3*(randn(N,1)); % tiny spread so it looks lively at V=0

avgVel = zeros(steps,1);
curr   = zeros(steps,1);
temp   = zeros(steps,1);

%% --- Figure & UI layout ---
scr = get(0,'screensize');
f = figure('Name','Electron Transport – Interactive','NumberTitle','off',...
           'Position',[100 100 1000 650],'Color','w');

% Animation
ax1 = subplot(2,2,1,'Parent',f);
hSc = scatter(ax1, x*1e9, y*1e9, 18, abs(vx), 'filled'); % color by speed
xlabel(ax1,'x (nm)'); ylabel(ax1,'y (nm)'); title(ax1,'Electrons in Channel');
xlim(ax1,[0 L*1e9]); ylim(ax1,[0 W*1e9]); axis(ax1,'ij'); box(ax1,'on');
colormap(ax1,'parula'); cb = colorbar(ax1); ylabel(cb,'|v_x| (m/s)');

% Average velocity plot
ax2 = subplot(2,2,2,'Parent',f);
hVel = plot(ax2, nan, nan, 'LineWidth',1.5);
xlabel(ax2,'Step'); ylabel(ax2,'\langle v_x \rangle (m/s)');
title(ax2,'Average Velocity'); grid(ax2,'on'); xlim(ax2,[1 steps]);

% Current plot
ax3 = subplot(2,2,3,'Parent',f);
hCur = plot(ax3, nan, nan, 'LineWidth',1.5);
xlabel(ax3,'Step'); ylabel(ax3,'Current (A)');
title(ax3,'Channel Current'); grid(ax3,'on'); xlim(ax3,[1 steps]);

% Temperature plot
ax4 = subplot(2,2,4,'Parent',f);
hTmp = plot(ax4, nan, nan, 'LineWidth',1.5);
xlabel(ax4,'Step'); ylabel(ax4,'Electron Temp (K)');
title(ax4,'Electron Temperature'); grid(ax4,'on'); xlim(ax4,[1 steps]);

% Slider (no callback, just polled inside loop)
biasSlider = uicontrol('Style','slider','Min',Vmin,'Max',Vmax,'Value',Vinit,...
    'Units','normalized','Position',[0.25 0.02 0.50 0.04]);
biasLabel  = uicontrol('Style','text','Units','normalized','BackgroundColor','w',...
    'Position',[0.25 0.00 0.50 0.02],...
    'String',sprintf('Bias Voltage = %.3f V', Vinit),'FontSize',10);

% Optional STOP toggle (polled, no callback)
stopBtn = uicontrol('Style','togglebutton','Units','normalized',...
    'Position',[0.82 0.02 0.12 0.04],'String','Stop','FontSize',10);

%% --- Main loop ---
% y-limits for velocity plot (auto-adjust slightly as we go)
vylim = 2e5;

for t = 1:steps
    if ~ishandle(f) || get(stopBtn,'Value')==1, break; end

    % Read slider value
    Vapp = get(biasSlider,'Value');
    set(biasLabel,'String',sprintf('Bias Voltage = %.3f V', Vapp));

    % Physics update
    Efield = Vapp / L;              % V/m
    a = (q/meff) * Efield;          % m/s^2
    vx = vx + a*dt;                 % accelerate in +x

    % Random scattering: some electrons lose drift (simple model)
    hit = rand(N,1) < gamma;
    vx(hit) = 0 + 3e3*randn(sum(hit),1);  % thermal-ish re-randomization

    % Update positions (periodic wrap)
    x = x + vx*dt;
    x = x - L.*floor(x./L);         % wrap [0,L)

    % Stats
    avgVel(t) = mean(vx);
    curr(t)   = q*N*avgVel(t)/L;    % simplistic 1D current estimate
    temp(t)   = T0 + mean(0.5*meff*vx.^2)/kB;

    % --- Update animation & plots ---
    set(hSc, 'XData', x*1e9, 'YData', y*1e9, 'CData', abs(vx));
    title(ax1, sprintf('Electrons in Channel  |  Step %d', t));

    set(hVel, 'XData', 1:t, 'YData', avgVel(1:t));
    if t>10
        vmax = max(abs(avgVel(1:t)))+1;
        vylim = max(vylim, 1.2*vmax);
    end
    ylim(ax2,[-vylim vylim]);

    set(hCur, 'XData', 1:t, 'YData', curr(1:t));
    % auto-scale current axis softly
    cmax = max(abs(curr(1:t)));
    if cmax == 0, cmax = 1; end
    ylim(ax3, [-1.2*cmax 1.2*cmax]);

    set(hTmp, 'XData', 1:t, 'YData', temp(1:t));
    tmin = min(temp(1:t)); tmax = max(temp(1:t));
    if tmin==tmax, tmax = tmin+1; end
    ylim(ax4, [tmin-5, tmax+5]);

    drawnow limitrate;
end

disp('Simulation finished. You can close the figure.');
