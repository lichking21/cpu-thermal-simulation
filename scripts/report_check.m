scriptDir = fileparts(mfilename('fullpath'));
run(fullfile(scriptDir, 'thermal_fan_setup.m'));
outputDir = fullfile(projectDir, 'results', 'verification');
if ~isfolder(outputDir), mkdir(outputDir); end

initial = [T(1); p.T_rad0; rpm(1)];
ode = @(s,x) thermal_fan_ode(s,x,power,fan_command,p);
[~,a] = ode15s(ode,t,initial,options);
strict = odeset('RelTol',1e-8,'AbsTol',1e-9,'MaxStep',0.125);
[~,b] = ode15s(ode,t,initial,strict);
fprintf('CONVERGENCE max CPU %.12g C; radiator %.12g C; fan %.12g RPM\n',max(abs(a-b),[],1));
fprintf('PARAMETERS G0 %.12g Gfan %.12g\n',p.G0,p.G_fan);
fprintf('DATA T0 %.12g n0 %.12g finaltime %.12g Pmin %.12g Pmax %.12g\n',T(1),rpm(1),t(end),min(P),max(P));
fprintf('RMSE CPU %.12g fan %.12g\n',sqrt(mean((a(:,1)-T).^2)),sqrt(mean((a(:,3)-rpm).^2)));
G=p.G0+p.G_fan;
eq=[p.T_amb+10/G+10*p.R_cpu;p.T_amb+10/G;2450];
res=thermal_fan_ode(0,eq,@(s) 10,@(s) 2450,p);
fprintf('EQUILIBRIUM CPU %.12g radiator %.12g residual %.12g\n',eq(1),eq(2),max(abs(res)));
zero=thermal_fan_ode(0,[24;24;2450],@(s) 0,@(s) 2450,p);
fprintf('ZERO LIMIT max derivative %.12g\n',max(abs(zero)));
f=figure('Visible','off','Color',[0.08 0.08 0.08],'Position',[0 0 1100 800]);
tiledlayout(3,1);
nexttile;plot(t,T,'Color',[1 1 0]);hold on;plot(t,a(:,1),'r','LineWidth',1.3);ylabel('Teplota CPU [°C]');legend('Měření','Model','Location','best');grid on;
nexttile;plot(t,P);ylabel('Příkon [W]');grid on;
nexttile;plot(t,rpm,'Color',[1 1 0]);hold on;plot(t,a(:,3),'b','LineWidth',1.3);xlabel('Čas [s]');ylabel('Otáčky [min^{-1}]');legend('Měření','Model');grid on;
formatReportFigure(f);
exportgraphics(f,fullfile(outputDir, 'report_response.png'),'Resolution',150,'BackgroundColor',[0.08 0.08 0.08]);
speeds=[2050;2450;2700;2450;2450];amb=[24;24;24;20;28];ys=zeros(numel(t),5);metrics=zeros(5,6);
for k=1:5
    pp=p;pp.T_amb=amb(k);
    [~,x]=ode15s(@(s,x)thermal_fan_ode(s,x,power,@(s)speeds(k),pp),t,initial,options);
    ys(:,k)=x(:,1);cross=find(t>=496 & x(:,1)<=50,1);delay=NaN;if ~isempty(cross),delay=t(cross)-496;end
    metrics(k,:)=[speeds(k),amb(k),max(x(:,1)),x(end,1),delay,t(end)];
end
writematrix(metrics,fullfile(outputDir, 'report_scenarios.csv'));
f=figure('Visible','off','Color',[0.08 0.08 0.08],'Position',[0 0 1100 750]);tiledlayout(2,1);
nexttile;plot(t,ys(:,1:3),'LineWidth',1.4);xlim([495 700]);ylabel('Teplota CPU [°C]');legend('2050 min^{-1}','2450 min^{-1}','2700 min^{-1}');title('Vliv otáček při teplotě okolí 24 °C');grid on;
nexttile;plot(t,ys(:,[4 2 5]),'LineWidth',1.4);xlim([495 700]);xlabel('Čas [s]');ylabel('Teplota CPU [°C]');legend('20 °C','24 °C','28 °C');title('Vliv okolí při požadavku 2450 min^{-1}');grid on;
formatReportFigure(f);
exportgraphics(f,fullfile(outputDir, 'report_scenarios.png'),'Resolution',150,'BackgroundColor',[0.08 0.08 0.08]);
save(fullfile(outputDir, 'report_checks.mat'),'p','a','b','initial','metrics');
function formatReportFigure(f)
axesList = findall(f, 'Type', 'axes');
set(axesList, 'Color', [0.08 0.08 0.08], 'XColor', 'white', ...
    'YColor', 'white', 'GridColor', [0.65 0.65 0.65]);
set(findall(f, 'Type', 'text'), 'Color', 'white');
set(findall(f, 'Type', 'legend'), 'Color', [0.08 0.08 0.08], ...
    'TextColor', 'white');
end
