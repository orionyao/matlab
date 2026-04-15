function T = CreateDatabase(TrainDatabasePath)
   


% Read the training library path and count the number of samples.
TrainFiles = dir(TrainDatabasePath);
Train_Number = 0;

for i = 1:size(TrainFiles,1)
    if not(strcmp(TrainFiles(i).name,'.')|strcmp(TrainFiles(i).name,'..')|strcmp(TrainFiles(i).name,'Thumbs.db'))
        Train_Number = Train_Number + 1; % Number of all images in the training database
    end
end


% Convert a 2D image into a 1D vector.
T = [];
for i = 1 : Train_Number
    
% jpg number
    str = int2str(i);
    str = strcat('\',str,'.jpg');
    str = strcat(TrainDatabasePath,str);
    
    img = imread(str);
    img = rgb2gray(img);
    
    [irow icol] = size(img);
   
    temp = reshape(img',irow*icol,1);   % 将二维矩阵转换为一维矩阵
    T = [T temp];                    
end